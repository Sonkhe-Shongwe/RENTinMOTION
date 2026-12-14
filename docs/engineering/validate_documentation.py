"""Validate single-owner documentation and regenerate its derived progress view."""
import argparse
import json
import posixpath
import re
import subprocess
from functools import lru_cache
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
REPORT = "docs/engineering/DEVELOPMENT_PROGRESS.md"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def cell(value):
    return str("Pending" if value is None else value).replace("|", r"\|").replace("\r\n", " ").replace("\n", " ").replace("\r", " ")


def render_progress(p):
    lines = [
        "# Development progress | generated report", "",
        "<!-- GENERATED: DEVELOPMENT_PROGRESS.json; python docs/engineering/validate_documentation.py --write-progress -->", "",
        f"Plan: {p['plan_version']}. As of: {p['as_of']}.", "",
        f"**{p['earned_points']}/{p['weights_total']} accepted points ({p['overall_percent']:g}%).** [Authoritative JSON](DEVELOPMENT_PROGRESS.json) · [Current execution state](../../CONTINUATION_STATE.json).", "",
        "| Phase | Package | Weight | Earned | Completion |",
        "|---|---|---:|---:|---:|",
    ]
    for phase in p["phases"]:
        total = sum(c["weight"] for c in phase["checks"])
        earned = sum(c["weight"] for c in phase["checks"] if c["status"] == "accepted")
        lines.append(f"| {phase['id']} | {cell(phase['title'])} | {total} | {earned} | {100*earned/total:.1f}% |")
    lines.extend([
        f"| Total | | {p['weights_total']} | {p['earned_points']} | {p['overall_percent']:.1f}% |",
        "", "## Rules", "", p["reporting_rules"], "", "## Check inventory", "",
    ])
    for phase in p["phases"]:
        lines.extend([
            f"### {phase['id']} | {phase['title']}", "",
            "| Check | Points | Acceptance criterion | Status | Evidence |",
            "|---|---:|---|---|---|",
        ])
        for c in phase["checks"]:
            lines.append(f"| {c['id']} | {c['weight']} | {cell(c['criterion'])} | {c['status']} | {cell(c['evidence'])} |")
        lines.append("")
    return "\n".join(lines) + "\n"


def validate(ref=None, write_progress=False):
    errors = []

    def check(condition, message):
        if not condition:
            errors.append(message)

    if ref:
        names = set(git("ls-tree", "-r", "--name-only", "-z", ref).decode().split("\0")) - {""}

        @lru_cache(maxsize=None)
        def read(name):
            return git("show", f"{ref}:{name}")
    else:
        names = set(git("ls-files", "-z").decode().split("\0")) - {""}

        @lru_cache(maxsize=None)
        def read(name):
            return (ROOT / name).read_bytes()

    directories = {posixpath.dirname(n) for n in names}
    for directory in list(directories):
        while directory:
            directories.add(directory)
            directory = posixpath.dirname(directory)

    def text(name):
        return read(name).decode("utf-8")

    def obj(name):
        return json.loads(text(name))

    state = obj("CONTINUATION_STATE.json")
    check(state.get("schema_version") == 3, "Expected state schema 3")
    required = {"checkpoint", "next_task", "active_context", "progress_register",
                "latest_application_evidence", "approval_reference", "reference_manifest",
                "historical_state", "previous_state", "documentation", "governance",
                "execution_directive", "progress_delta", "blockers"}
    forbidden = {"weighted_progress", "destination_ci", "approval_gate", "constraints",
                 "progress", "references", "design_direction_approval", "d2_system"}
    check(required <= state.keys(), "Missing required state fields")
    check(not forbidden.intersection(state), "Duplicate authority fields in state")
    if errors:
        raise SystemExit("\n".join(errors))
    raw = text("CONTINUATION_STATE.json")
    check(len(raw) <= 6000 and len(raw.splitlines()) <= 150, "Live state exceeds maintenance target")
    manifest = obj(state["reference_manifest"])
    historical = manifest["references"]
    check(len(historical) == len(set(historical)), "Duplicate historical paths")
    check(set(historical) <= names, f"Missing historical paths: {sorted(set(historical)-names)}")
    for label in ("historical_state", "previous_state"):
        archive = state[label]
        check(read(archive["path"]) == git("show", archive["source"] + ":CONTINUATION_STATE.json"),
              f"{label} differs from pinned Git bytes")
    archive = obj(state["historical_state"]["path"])
    check(set(historical) == set(archive["references"]), "Historical manifest differs from archived state")
    active = state["active_context"]
    for group in ("entry", "current_task", "acceptance"):
        items = active[group]
        check(len(items) == len(set(items)), f"Duplicate paths in active_context.{group}")
        check(all(isinstance(item, str) and item.strip() for item in items),
              f"Invalid path in active_context.{group}")
    check(bool(re.fullmatch(r"[0-9a-fA-F]{40}", str(state.get("last_verified_parent", "")))),
          "Invalid last_verified_parent identity")
    pointers = active["entry"] + active["current_task"] + active["acceptance"]
    pointers += [
        state["progress_register"], state["latest_application_evidence"],
        state["approval_reference"]["path"], state["approval_reference"]["contract"],
        state["governance"], state["execution_directive"], state["reference_manifest"],
        state["historical_state"]["path"], state["previous_state"]["path"],
        *state["documentation"].values(),
    ]
    check(set(pointers) <= names, f"Missing live pointers: {sorted(set(pointers)-names)}")
    check(type(state["next_task"].get("owner_action_required")) is bool,
          "Next task must explicitly declare owner action requirement")
    check(bool(state["next_task"].get("action", "").strip()), "Next task action is empty")
    if errors:
        raise SystemExit("\n".join(errors))
    approval = state["approval_reference"]
    check(bool(re.search(r"(?<![\w-])" + re.escape(approval["decision_id"]) + r"(?![\w-])",
                         text(approval["path"]))), "Applicable decision ID absent")
    ev = obj(state["latest_application_evidence"])
    check(bool(re.fullmatch(r"[0-9a-fA-F]{40}", str(ev.get("source", "")))) and
          bool(ev.get("run_id", ev.get("run"))),
          "Evidence missing source or run")
    progress = obj(state["progress_register"])
    checks = [c for phase in progress["phases"] for c in phase["checks"]]
    check(len({c["id"] for c in checks}) == len(checks), "Duplicate check IDs")
    check(all(c["weight"] > 0 for c in checks), "Non-positive weight")
    check(len({phase["id"] for phase in progress["phases"]}) == len(progress["phases"]),
          "Duplicate phase IDs")
    check(all(c.get("evidence") for c in checks if c["status"] == "accepted"),
          "Accepted check lacks evidence")
    total = sum(c["weight"] for c in checks)
    earned = sum(c["weight"] for c in checks if c["status"] == "accepted")
    check(total == progress["weights_total"] and earned == progress["earned_points"],
          "Weighted totals disagree")
    check(total > 0 and abs(progress["overall_percent"] - 100 * earned / total) < 0.0001,
          "Overall percent disagrees")
    next_id = state["next_task"]["id"]
    if next_id == "COMPLETE":
        check(all(c["status"] == "accepted" for c in checks) and earned == total,
              "Terminal state requires every weighted check accepted")
        check(state["next_task"]["owner_action_required"] is False and state["blockers"] == [],
              "Terminal state must have no pending owner action or blocker")
    else:
        check(any(c["id"] == next_id and c["status"] != "accepted" for c in checks),
              "Next task is absent or already accepted")
    rendered = render_progress(progress)
    if write_progress:
        if ref:
            raise SystemExit("--write-progress cannot modify an immutable revision")
        if errors:
            raise SystemExit("\n".join(errors))
        (ROOT / REPORT).write_bytes(rendered.encode("utf-8"))
    # Normalize checkout line endings, but check every other byte of the derived view.
    check(text(REPORT).replace("\r\n", "\n") == rendered, "Generated progress report drift; regenerate")
    count = 0
    docs = sorted(n for n in names if n.endswith(".md"))
    pattern = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)\)")
    for name in docs:
        for match in pattern.finditer(text(name)):
            target = urlsplit(match.group(1))
            if target.scheme or target.netloc or not target.path:
                continue
            dest = posixpath.normpath(posixpath.join(posixpath.dirname(name), unquote(target.path)))
            count += 1
            check(dest in names or dest in directories, f"Broken relative link: {name} -> {dest}")
    # Parse all engineering JSON records, not only those selected by live state.
    engineering_json = sorted(n for n in names if n.startswith("docs/engineering/") and n.endswith(".json"))
    for name in engineering_json:
        try:
            obj(name)
        except (ValueError, UnicodeError) as exc:
            check(False, f"Invalid engineering JSON: {name}: {exc}")
    # Preserve historical gaps/order; reject duplicate numbered entries across archives.
    history_files = sorted(n for n in docs if re.fullmatch(
        r"docs/engineering/CHECKPOINT_HISTORY(?:_THROUGH_\d+|_\d+_TO_\d+)?\.md", n))
    checkpoint_owners = {}
    for name in history_files:
        for number in re.findall(r"^## (\d+) \|", text(name), re.M):
            check(number not in checkpoint_owners,
                  f"Duplicate checkpoint {number}: {name} and {checkpoint_owners.get(number)}")
            checkpoint_owners[number] = name
    # Static routing pages must not revert to hand-maintained numeric progress/CI summaries.
    for name in ("START_HERE.md", "docs/engineering/MASTER_ROADMAP.md",
                 "docs/qa/ACCEPTANCE_REGISTER.md", "docs/engineering/KNOWN_ISSUES.md"):
        check(not re.search(r"\b\d+/\d+\s+(?:accepted|CTests|tests|per OS)|\b\d+%\s+(?:accepted|complete)",
                            text(name), re.I), f"Manual live status summary in {name}")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"Documentation PASS: {len(docs)} Markdown files, {count} relative paths; "
          f"{len(historical)} historical references, {len(set(pointers))} live pointers; "
          f"{len(checks)} checks, {earned}/{total} accepted; {len(raw)} state characters; "
          f"{len(engineering_json)} engineering JSON records; {len(checkpoint_owners)} numbered history entries. "
          "External URLs, anchors and remote CI freshness are not checked.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ref", help="Optional immutable Git revision")
    parser.add_argument("--write-progress", action="store_true", help="Regenerate readable progress")
    args = parser.parse_args()
    validate(args.ref, args.write_progress)
