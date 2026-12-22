"""Exercise two external QML revisions and rollback with the same native executable."""
import hashlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def run(exe, *args, ok=True):
    result = subprocess.run([str(exe), *map(str, args)], capture_output=True,
                            text=True, timeout=30)
    print(result.stdout, result.stderr)
    if (result.returncode == 0) != ok:
        raise AssertionError((args, result.returncode))


def main():
    exe, source = map(Path, sys.argv[1:])
    exe = exe.resolve()
    digest = hashlib.sha256(exe.read_bytes()).hexdigest()
    with tempfile.TemporaryDirectory(prefix="rim-ldw-test-") as tmp:
        root = Path(tmp)
        for file in source.glob("*.qml"):
            shutil.copyfile(file, root / file.name)
        main = root / "Main.qml"
        original = main.read_text(encoding="utf-8")
        anchor = ('title: p7SqlLabEnabled ? "RENTinMOTION · SQLite Lab"\n'
                  '                          : primarySqliteWorkspace ? "RENTinMOTION · Local Workspace"\n'
                  '                          : "RENTinMOTION · Temporary Evaluation"')
        assert original.count(anchor) == 1
        for title in ("LIVE review A", "LIVE review B", "LIVE review A"):
            main.write_text(original.replace(anchor, 'title: "' + title + '"'), encoding="utf-8")
            run(exe, "--ldw-preview", root, "--ldw-preview-smoke", title)
        assert hashlib.sha256(exe.read_bytes()).hexdigest() == digest
        run(exe, "--ldw-preview", root / "missing", ok=False)
        run(exe, "--ldw-preview", root, "--persistent-sqlite-demo", ok=False)
        main.write_text("invalid qml {", encoding="utf-8")
        run(exe, "--ldw-preview", root, ok=False)
    print("LDW external A/B/A and refusal checks PASS; embedded executable unchanged")


if __name__ == "__main__":
    main()
