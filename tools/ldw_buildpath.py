"""Bounded Windows build paths with full revision ownership; never delete old caches."""
import re

# Current Qt generated dependency paths require up to 141 characters below
# the build root. Reserve 150 and leave a margin below CMake's 250 limit.
ROOT_LIMIT = 95
MARKER = ".ldw-revision"


def compact_directory(work, revision, compatible, reserve=False):
    if not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError("Compact build requires an exact full Git revision.")
    root = work / "b"
    for index in range(1000):
        name = revision[:12] + (f"-{index}" if index else "")
        candidate = root / name
        units = len(str(candidate).encode("utf-16-le")) // 2
        if units > ROOT_LIMIT:
            raise ValueError(f"Windows build path preflight: {units} > {ROOT_LIMIT} characters: {candidate}. Use a shorter workspace path; existing builds retained.")
        if candidate.exists():
            marker = candidate / MARKER
            if candidate.is_dir() and marker.is_file() and marker.read_text(encoding="ascii") == revision + "\n" and compatible(candidate):
                return candidate
            continue
        if not reserve:
            return candidate
        root.mkdir(parents=True, exist_ok=True)
        try:
            candidate.mkdir()
        except FileExistsError:
            continue
        with (candidate / MARKER).open("x", encoding="ascii") as marker:
            marker.write(revision + "\n")
        return candidate
    raise ValueError("No free compact build slot; existing builds retained.")
