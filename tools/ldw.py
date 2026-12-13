"""RENTinMOTION LIVE review launcher; Python standard library, Git and existing Qt build tools."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

QML = "spikes/qtquick_p2/"
REPO = "sonkhe-shongwe/rentalstudio-development"
DOCS = {"START_HERE.md", "AGENTS.md", "CONTINUATION_STATE.json"}


def git(repo, *args):
    return subprocess.check_output(["git", "-C", str(repo), *args])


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
    p.add_argument("--qt-prefix", type=Path, help="Existing local Qt CMake prefix for bootstrap/rebuild")
    p.add_argument("action", choices=["bootstrap", "rebuild", "sync", "launch", "refresh", "rollback", "mark-good", "diagnostics"])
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
    if action in ("bootstrap", "rebuild"):
        if action == "bootstrap" and state:
            raise ValueError("Already bootstrapped; use rebuild explicitly.")
        if not args.qt_prefix or not args.qt_prefix.is_dir():
            raise ValueError("Supply an existing Qt 6.5+ installation with --qt-prefix.")
        base = revision(repo, "HEAD")
        # The checkout must be explicitly at the intended source; no resets or auto checkout.
        build = work / "build" / base
        subprocess.run(["cmake", "-S", str(repo), "-B", str(build),
                        "-DCMAKE_PREFIX_PATH=" + str(args.qt_prefix.resolve()),
                        "-DCMAKE_BUILD_TYPE=Release", "-DBUILD_TESTING=ON",
                        "-DBUILD_QTQUICK_P2_SPIKE=ON", "-DBUILD_P7_SQLITE_SANDBOX=ON",
                        "-DBUILD_R2_INTER_FONT_TRIAL=OFF"], check=True)
        subprocess.run(["cmake", "--build", str(build), "--config", "Release",
                        "--target", "rental_studio_qtquick_spike", "--parallel", "2"], check=True)
        clean(repo)
        if revision(repo, "HEAD") != base:
            raise ValueError("Checkout changed during build.")
        name = "rental_studio_qtquick_spike" + (".exe" if os.name == "nt" else "")
        candidates = [build / QML / "Release" / name, build / QML / name]
        exe = next((x for x in candidates if x.is_file()), None)
        if exe is None:
            raise ValueError("Built executable not found; inspect CMake output.")
        state = {"backend": base, "active": base, "good": None, "exe": str(exe),
                 "exe_sha256": sha(exe), "qt_prefix": str(args.qt_prefix.resolve())}
        materialize(repo, work, state, base)
        save(work, state)
        print("Built LIVE backend; review before mark-good. Native QA is separate.")
        return
    if not state:
        raise ValueError("Bootstrap required first.")
    exe = Path(state["exe"])
    if not exe.is_file() or sha(exe) != state["exe_sha256"]:
        raise ValueError("Backend executable identity changed; rebuild required.")
    if action in ("sync", "refresh"):
        subprocess.run(["git", "-C", str(repo), "fetch", "origin", "main"], check=True)
        target = revision(repo, "FETCH_HEAD")
        subprocess.run(["git", "-C", str(repo), "merge-base", "--is-ancestor", state["active"], target], check=True)
        materialize(repo, work, state, target)
        state["active"] = target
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
        env = os.environ.copy()
        env["PATH"] = str(Path(state["qt_prefix"]) / "bin") + os.pathsep + env.get("PATH", "")
        subprocess.run([str(exe), "--ldw-preview", str(root)], env=env, check=True)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        print("LDW refused:", exc, file=sys.stderr)
        sys.exit(1)
