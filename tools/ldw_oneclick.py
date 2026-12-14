"""Synchronize and review in the existing Royal Graphite LDW folders."""
import json
from pathlib import Path
import subprocess
import sys

sys.dont_write_bytecode = True
import ldw

BRANCH = "integration/royal-graphite"


def run(repo, work, seed):
    ldw.identity(repo)
    ldw.clean(repo)
    if not work.is_dir():
        raise ValueError(f"Existing review workspace not found: {work}; nothing created.")
    local = ldw.git(repo, "rev-parse", "--abbrev-ref", "HEAD").decode().strip()
    if local not in ("HEAD", BRANCH):
        raise ValueError(f"Refusing to advance unrelated local branch {local}.")
    before = ldw.revision(repo, "HEAD")
    ldw.toolchain.run_stage("synchronize", ["git", "-C", str(repo), "fetch", "origin", "refs/heads/" + BRANCH])
    target = ldw.revision(repo, "FETCH_HEAD")
    if before != target:
        try:
            ldw.git(repo, "merge-base", "--is-ancestor", before, target)
        except subprocess.CalledProcessError as exc:
            raise ValueError("Local source diverged from the candidate; preserve it and reconcile before updating.") from exc
        ldw.clean(repo)
        ldw.toolchain.run_stage("fast-forward", ["git", "-C", str(repo), "merge", "--ff-only", target])
    ldw.clean(repo)
    if ldw.revision(repo, "HEAD") != target:
        raise ValueError("Source revision changed during synchronization.")
    launcher = repo / "tools" / "ldw.py"
    command = [sys.executable, "-B", str(launcher), "--repo", str(repo), "--workspace", str(work),
               "--branch", BRANCH, "--revision", target]
    state_path = work / "state.json"
    if state_path.is_file():
        raw = state_path.read_bytes()
        state = json.loads(raw)
        if state["backend"] != target:
            # Save old state alongside its original build; never overwrite a conflicting archive.
            archive = work / ("state-" + state["backend"] + ".json")
            if archive.exists() and archive.read_bytes() != raw:
                raise ValueError(f"Existing state archive differs: {archive}; preserve it before rebuilding.")
            if not archive.exists():
                with archive.open("xb") as saved:
                    saved.write(raw)
            ldw.toolchain.run_stage("rebuild", command + ["rebuild"])
    else:
        command += ["--reuse-workspace", str(seed)]
    ldw.toolchain.run_stage("review", command + ["review"])


def main():
    repo = Path(__file__).resolve().parents[1]
    root = repo.parent
    if repo.name != "Source-RoyalGraphite-QA":
        raise ValueError("Run from the existing Source-RoyalGraphite-QA checkout; do not use main or Codex's workspace.")
    run(repo, root / "Workspace-RoyalGraphite-QA", root / "Workspace-GrandTour")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as exc:
        print("RENTinMOTION refused:", exc, file=sys.stderr)
        sys.exit(1)
