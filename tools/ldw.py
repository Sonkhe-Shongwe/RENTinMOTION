"""RENTinMOTION LIVE review launcher; Python standard library, Git and existing Qt build tools."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import re

import ldw_toolchain as toolchain

QML = "spikes/qtquick_p2/"
REPO = "sonkhe-shongwe/rentalstudio-development"
DOCS = {"START_HERE.md", "AGENTS.md", "CONTINUATION_STATE.json"}


def git(repo, *args):
    try:
        return subprocess.check_output(["git", "-C", str(repo), *args])
    except FileNotFoundError as exc:
        raise ValueError("Git executable not found; restore the existing Git installation to PATH.") from exc


def clean(repo):
    if git(repo, "status", "--porcelain", "--untracked-files=all").strip():
        raise ValueError("Review checkout is dirty; preserve unpublished work and use a separate clean checkout.")


def identity(repo):
    remote = git(repo, "remote", "get-url", "origin").decode().strip().lower().removesuffix(".git")
    if remote not in {"https://github.com/" + REPO, "git@github.com:" + REPO}:
        raise ValueError("Unexpected origin; use a dedicated RentalStudio-Development checkout.")


def revision(repo, ref):
    return git(repo, "rev-parse", "--verify", ref + "^{commit}").decode().strip()


def qml_paths(repo, rev):
    paths = git(repo, "ls-tree", "-r", "--name-only", "-z", rev, QML).decode().split("\0")
    return {p for p in paths if p.startswith(QML) and p.endswith(".qml") and "/" not in p[len(QML):]}


def compatible(repo, base, rev):
    allowed = qml_paths(repo, base)
    if allowed != qml_paths(repo, rev):
        raise ValueError("QML module inventory changed; rebuild required.")
    changed = git(repo, "diff", "--name-only", "--no-renames", "-z", base, rev).decode().split("\0")
    bad = [p for p in changed if p and p not in allowed and p not in DOCS and not p.startswith("docs/")]
    # Documentation can contain compiled branding and model references: do not allow any
    # non-Markdown/JSON engineering docs, nor design/product changes, in a compatible delta.
    bad += [p for p in changed if p.startswith("docs/") and
            not (p.startswith("docs/engineering/") or p.startswith("docs/qa/"))]
    if bad:
        raise ValueError("Native/resource/tool changes require rebuild: " + ", ".join(sorted(set(bad))))


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def save(work, state):
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=work, delete=False) as f:
        json.dump(state, f, indent=2)
        tmp = Path(f.name)
    os.replace(tmp, work / "state.json")


def materialize(repo, work, state, rev):
    compatible(repo, state["backend"], rev)
    root = work / "qml" / rev
    root.mkdir(parents=True, exist_ok=True)
    for path in sorted(qml_paths(repo, rev)):
        data = git(repo, "show", rev + ":" + path)
        target = root / Path(path).name
        if target.exists() and target.read_bytes() != data:
            raise ValueError("Review snapshot was modified; preserve it and use a fresh workspace: " + str(target))
        if not target.exists():
            target.write_bytes(data)
    if {p.name for p in root.iterdir()} != {Path(p).name for p in qml_paths(repo, rev)}:
        raise ValueError("Unexpected files in review snapshot")
    return root


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo", required=True, type=Path)
    p.add_argument("--workspace", required=True, type=Path)
    p.add_argument("--qt-prefix", type=Path, help="Existing Qt CMake prefix; optional when reusing a successful workspace")
    p.add_argument("--reuse-workspace", type=Path, help="Read tool paths from an existing successful LDW build; never modify it")
    p.add_argument("--branch", help="Remote branch for LIVE sync/refresh (default: saved branch or main)")
    p.add_argument("--revision", help="Require this exact full Git commit for review/build or fetched sync target")
    p.add_argument("action", choices=["bootstrap", "rebuild", "sync", "launch", "refresh", "rollback", "mark-good", "diagnostics", "preflight", "review"])
    args = p.parse_args()
    repo, work = args.repo.resolve(), args.workspace.resolve()
    if repo == work or repo in work.parents or work in repo.parents:
        raise ValueError("Source checkout and workspace must be separate directories.")
    identity(repo)
    clean(repo)
    work.mkdir(parents=True, exist_ok=True)
    path = work / "state.json"
    state = json.loads(path.read_text(encoding="utf-8")) if path.exists() else None
    action = args.action
    branch = args.branch or (state or {}).get("branch", "main")
    git(repo, "check-ref-format", "refs/heads/" + branch)
    pin = args.revision
    if pin and not re.fullmatch(r"[0-9a-fA-F]{40}", pin):
        raise ValueError("--revision must be a full 40-character Git commit.")
    if pin:
        pin = pin.lower()
    if action == "review" and not pin:
        raise ValueError("Embedded review requires --revision to pin the exact application source.")
    base = revision(repo, "HEAD")
    if pin and action not in ("sync", "refresh") and base != pin:
        raise ValueError(f"Checkout revision mismatch: expected {pin}, found {base}; no automatic checkout.")
    reuse = args.reuse_workspace.resolve() if args.reuse_workspace else None
    if action == "preflight" or (action == "diagnostics" and not state):
        tc = toolchain.discover(work, state, reuse, args.qt_prefix)
        print(json.dumps({"mode": "preflight only", "source": base, "branch": branch,
                          "toolchain": tc, "build_dir": str(toolchain.build_directory(work, base, repo, tc))}, indent=2))
        toolchain.run_stage("CMake preflight", [tc["cmake"], "--version"], toolchain.environment(tc))
        return
    if action in ("bootstrap", "rebuild") or (action == "review" and not state):
        if action == "bootstrap" and state:
            raise ValueError("Already bootstrapped; use rebuild explicitly.")
        tc = toolchain.discover(work, state, reuse, args.qt_prefix)
        build = toolchain.build_directory(work, base, repo, tc, reserve=True)
        env = toolchain.environment(tc)
        print(json.dumps({"source": base, "build_dir": str(build), "toolchain": tc}, indent=2), flush=True)
        toolchain.run_stage("CMake preflight", [tc["cmake"], "--version"], env)
        toolchain.run_stage("configure", toolchain.configure_args(repo, build, tc), env)
        toolchain.run_stage("compile", [tc["cmake"], "--build", str(build), "--config", "Release",
                                       "--target", "rental_studio_qtquick_spike", "--parallel", "2"], env)
        clean(repo)
        if revision(repo, "HEAD") != base:
            raise ValueError("Checkout changed during build.")
        name = "rental_studio_qtquick_spike" + (".exe" if os.name == "nt" else "")
        candidates = [build / QML / "Release" / name, build / QML / name]
        exe = next((x for x in candidates if x.is_file()), None)
        if exe is None:
            raise ValueError(f"Compile completed but executable not found in {build}; inspect CMake output.")
        state = {"backend": base, "active": base, "good": None, "exe": str(exe),
                 "exe_sha256": sha(exe), "qt_prefix": tc["qt_prefix"],
                 "build_dir": str(build), "toolchain": tc, "branch": branch}
        materialize(repo, work, state, base)
        save(work, state)
        print("Built backend; native review is separate from acceptance.", flush=True)
        if action != "review":
            return
    if not state:
        raise ValueError("Bootstrap required first.")
    exe = Path(state["exe"])
    if not exe.is_file() or sha(exe) != state["exe_sha256"]:
        raise ValueError("Backend executable identity changed; rebuild required.")
    if action == "review":
        if state["backend"] != pin:
            raise ValueError("Embedded review backend differs from pinned source; use a separate workspace or explicit rebuild.")
        tc = state.get("toolchain") or toolchain.discover(work, state, reuse, args.qt_prefix)
        print(json.dumps({"mode": "QA embedded fictional; disposable records", "source": pin,
                          "exe": str(exe), "exe_sha256": state["exe_sha256"]}, indent=2), flush=True)
        toolchain.run_stage("embedded review launch", [str(exe)], toolchain.environment(tc), cwd=work)
        return
    if action in ("sync", "refresh"):
        toolchain.run_stage("fetch branch " + branch, ["git", "-C", str(repo), "fetch", "origin", "refs/heads/" + branch])
        target = revision(repo, "FETCH_HEAD")
        if pin and target != pin:
            raise ValueError(f"Fetched branch tip differs from pinned revision: {target}")
        subprocess.run(["git", "-C", str(repo), "merge-base", "--is-ancestor", state["active"], target], check=True)
        materialize(repo, work, state, target)
        state["active"] = target
        state["branch"] = branch
        save(work, state)
    elif action == "rollback":
        if not state["good"]:
            raise ValueError("No explicitly reviewed last-known-good revision.")
        materialize(repo, work, state, state["good"])
        state["active"] = state["good"]
        save(work, state)
    elif action == "mark-good":
        materialize(repo, work, state, state["active"])
        state["good"] = state["active"]
        save(work, state)
    print(json.dumps({"mode": "LIVE fictional; disposable records per launch", **state}, indent=2), flush=True)
    if action in ("launch", "refresh"):
        root = materialize(repo, work, state, state["active"])
        tc = state.get("toolchain") or {"qt_prefix": state["qt_prefix"]}
        toolchain.run_stage("LIVE launch", [str(exe), "--ldw-preview", str(root)], toolchain.environment(tc))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        print("LDW refused:", exc, file=sys.stderr)
        sys.exit(1)
