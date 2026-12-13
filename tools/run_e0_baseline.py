"""Run opt-in Qt diagnostics. No physical presentation or cold-cache claim."""
import argparse
import json
import math
import pathlib
import platform
import subprocess
import tempfile
from collections import defaultdict

OPERATIONS = (
    "keyboard_workspace", "keyboard_sidebar", "controller_filter",
    "controller_inspector", "programmatic_gallery_scroll", "controller_quote_valid",
    "controller_booking_rejected", "controller_booking_commit",
)

def stats(values):
    values = sorted(v for v in values if isinstance(v, (float, int)) and not isinstance(v, bool))
    if not values:
        return {"n": 0, "p50": None, "p95": None}
    return {"n": len(values), "p50": values[math.ceil(.50 * len(values))-1],
            "p95": values[math.ceil(.95 * len(values))-1]}

def summarize(data, mode):
    if data["schema"] != 1 or data["mode"] != mode or data["operation_failures"]:
        raise ValueError("Unexpected diagnostic schema/mode or failed operations")
    if data["metadata"]["fixture_vehicles"] != 131:
        raise ValueError("Incorrect fictional fixture")
    groups = defaultdict(list)
    for row in data["trials"]:
        if not row["ok"]:
            raise ValueError("Failed operation")
        groups[row["operation"]].append(row)
    if mode == "runtime" and (set(groups) != set(OPERATIONS) or
            any(sorted(r["trial"] for r in rows) != list(range(30)) for rows in groups.values())):
        raise ValueError("Expected exactly 30 trials per operation")
    if mode == "startup" and groups:
        raise ValueError("Unexpected startup operations")
    summary = {}
    for kind, rows in groups.items():
        intervals = [v for row in rows for v in row["qt_swap_intervals_ms"]]
        summary[kind] = {
            "command_ms": stats([row["command_ms"] for row in rows]),
            "state_observed_ms": stats([row["state_observed_ms"] for row in rows]),
            "state_to_next_qt_swap_ms": stats([row["state_to_next_qt_swap_ms"] for row in rows]),
            # Optional for historical schema-1 reports; null stays missing.
            "action_to_first_observed_qt_swap_ms": stats([
                row.get("action_to_first_observed_qt_swap_ms") for row in rows]),
            "qt_swap_intervals_ms": stats(intervals),
            "qt_intervals_over_25_ms": sum(v > 25 for v in intervals),
            "qt_intervals_over_50_ms": sum(v > 50 for v in intervals),
        }
        if kind == "controller_inspector" and any("sync_photo_profile" in row for row in rows):
            profiles = [row.get("sync_photo_profile") for row in rows]
            if not all(isinstance(p, dict) for p in profiles):
                raise ValueError("Incomplete inspector synchronous photo profile")
            fields = ("details", "availability", "image")
            for profile in profiles:
                for field in fields:
                    calls, elapsed = profile.get(field + "_calls"), profile.get(field + "_ms")
                    if type(calls) is not int or calls < 0 or type(elapsed) not in (int, float) or not math.isfinite(elapsed) or elapsed < 0 or (calls == 0 and elapsed != 0):
                        raise ValueError("Invalid inspector synchronous photo profile")
            summary[kind]["sync_photo_profile"] = {
                field: {"calls_total": sum(p[field + "_calls"] for p in profiles),
                        "per_selection_ms": stats([p[field + "_ms"] for p in profiles])}
                for field in fields
            }
            cache_fields = ("preview_cache_hits", "preview_cache_misses")
            if any(any(field in p for field in cache_fields) for p in profiles):
                for profile in profiles:
                    if any(type(profile.get(field)) is not int or profile[field] < 0
                           for field in cache_fields):
                        raise ValueError("Invalid inspector preview cache counts")
                    if sum(profile[field] for field in cache_fields) > profile["image_calls"]:
                        raise ValueError("Inspector preview cache counts exceed image calls")
                summary[kind]["sync_photo_profile"]["preview_cache"] = {
                    field: sum(p[field] for p in profiles) for field in cache_fields
                }
    return summary

def windows_hardware():
    if platform.system() != "Windows":
        return {"os": platform.system(), "machine": platform.machine()}
    command = """
$ErrorActionPreference = 'Stop'
$c = Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors
$g = Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,CurrentRefreshRate
$m = Get-CimInstance Win32_ComputerSystem | Select-Object TotalPhysicalMemory
$o = Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber
@{cpu=@($c);gpu=@($g);memory=$m;os=$o} | ConvertTo-Json -Depth 5 -Compress
"""
    try:
        return json.loads(subprocess.check_output(
            ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", command],
            text=True, timeout=30))
    except (OSError, subprocess.SubprocessError, ValueError):
        return {"unavailable": True}

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--exe", required=True, type=pathlib.Path)
    p.add_argument("--output", required=True, type=pathlib.Path)
    p.add_argument("--mode", choices=("runtime","startup"), default="runtime")
    p.add_argument("--count", type=int, default=1)
    p.add_argument("--condition", choices=("hosted","warm","fresh-boot-candidate","unspecified"), default="unspecified")
    args = p.parse_args()
    exe = args.exe.resolve(strict=True)
    if not 1 <= args.count <= 10:
        p.error("Count must be 1..10")
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    samples = []
    for i in range(args.count):
        with tempfile.TemporaryDirectory(prefix="rental-e0-probe-") as work:
            work = pathlib.Path(work)
            flag = "--e0-runtime-probe" if args.mode == "runtime" else "--e0-startup-probe"
            run = subprocess.run([str(exe), flag], cwd=work, capture_output=True, timeout=180)
            (out / f"run-{i+1}.log").write_bytes(run.stdout + b"\n" + run.stderr)
            source = work / "e0-runtime-probe.json"
            if not source.exists():
                raise RuntimeError(f"No diagnostic JSON; exit {run.returncode}")
            data = json.loads(source.read_text(encoding="utf-8"))
            (out / f"run-{i+1}.json").write_text(json.dumps(data, indent=2), encoding="utf-8")
            if run.returncode:
                raise RuntimeError(f"Probe exit {run.returncode}; raw report preserved")
            samples.append({"startup_ms": data["startup_ms_to_first_observed_qt_swap"],
                            "operations": summarize(data,args.mode)})
    report = {"mode": args.mode, "condition_label_only": args.condition,
              "hardware": windows_hardware(), "samples": samples,
              "startup_qt_swap_ms": stats([s["startup_ms"] for s in samples]),
              "limitation": "Qt frameSwapped signal timestamps and state observations are not actual displayed frames or input-to-photon measurements. Fresh boot is user-labelled, not verified cold cache."}
    (out/"summary.json").write_text(json.dumps(report,indent=2), encoding="utf-8")
    for sample in samples:
        profile = sample["operations"].get("controller_inspector", {}).get("sync_photo_profile")
        if profile is not None:
            print("Inspector synchronous photo profile (calling thread only): " + json.dumps(profile, sort_keys=True))
    print(f"Diagnostic reports saved: {out}")

if __name__ == "__main__":
    main()
