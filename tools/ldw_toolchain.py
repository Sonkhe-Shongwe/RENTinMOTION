"""Recover an existing local build toolchain without modifying its cache."""
import json
import os
from pathlib import Path
import shutil
import subprocess


def cache_values(path):
    values = {}
    if path.is_file():
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            key, sep, value = line.partition("=")
            if sep and ":" in key and not key.startswith(("//", "#")):
                values[key.split(":", 1)[0]] = value
    return values


def workspace_cache(work, state):
    if not state:
        return {}
    folder = Path(state.get("build_dir") or work / "build" / state["backend"])
    return cache_values(folder / "CMakeCache.txt")


def read_seed(work):
    path = work / "state.json"
    if not path.is_file():
        raise ValueError(f"Reuse workspace has no successful state: {path}")
    state = json.loads(path.read_text(encoding="utf-8-sig"))
    cache = workspace_cache(work, state)
    if not cache:
        raise ValueError(f"Reuse workspace has no CMakeCache.txt: {work}")
    return state, cache


def executable(label, candidate, fallback=None):
    if candidate and not candidate.endswith("-NOTFOUND"):
        path = Path(candidate)
        if path.is_file():
            return str(path.resolve())
        found = shutil.which(candidate)
        if found:
            return str(Path(found).resolve())
    if fallback:
        found = shutil.which(fallback)
        if found:
            return str(Path(found).resolve())
    raise ValueError(f"Missing {label}: {candidate or fallback or '(not configured)'}. Reuse a successful workspace or restore that existing tool.")


def discover(work, state, reuse=None, qt_prefix=None):
    seed, cache = read_seed(reuse) if reuse else (state or {}, workspace_cache(work, state))
    saved = seed.get("toolchain", {})
    qt = Path(qt_prefix or seed.get("qt_prefix") or os.environ.get("CMAKE_PREFIX_PATH", ""))
    if not (qt / "lib" / "cmake" / "Qt6" / "Qt6Config.cmake").is_file():
        raise ValueError(f"Missing Qt6 CMake configuration under {qt}; specify --qt-prefix or --reuse-workspace.")
    qt = qt.resolve()
    cmake = executable("CMake", cache.get("CMAKE_COMMAND") or saved.get("cmake"), "cmake")
    generator = cache.get("CMAKE_GENERATOR") or saved.get("generator") or os.environ.get("CMAKE_GENERATOR")
    cxx = cache.get("CMAKE_CXX_COMPILER") or saved.get("cxx") or os.environ.get("CXX")
    make = cache.get("CMAKE_MAKE_PROGRAM") or saved.get("make")
    if not generator and shutil.which("ninja"):
        generator = "Ninja"
    if generator and "Ninja" in generator:
        make = executable("Ninja", make, "ninja")
    elif make:
        make = executable("build program", make)
    if cxx:
        cxx = executable("C++ compiler", cxx)
    elif os.name == "nt" and generator and "Ninja" in generator:
        raise ValueError("C++ compiler not configured for Windows Ninja; use --reuse-workspace pointing to a successful build.")
    cc = cache.get("CMAKE_C_COMPILER") or saved.get("cc")
    if cc:
        cc = executable("C compiler", cc)
    return {"qt_prefix": str(qt), "cmake": cmake, "generator": generator,
            "cxx": cxx, "cc": cc, "make": make,
            "platform": cache.get("CMAKE_GENERATOR_PLATFORM") or saved.get("platform"),
            "toolset": cache.get("CMAKE_GENERATOR_TOOLSET") or saved.get("toolset")}


def environment(tc):
    env = os.environ.copy()
    directories = [str(Path(tc["qt_prefix"]) / "bin")]
    for key in ("cmake", "cxx", "cc", "make"):
        if tc.get(key):
            directories.append(str(Path(tc[key]).parent))
    env["PATH"] = os.pathsep.join(list(dict.fromkeys(directories)) + [env.get("PATH", "")])
    if tc.get("cxx"):
        env["CXX"] = tc["cxx"]
    if tc.get("cc"):
        env["CC"] = tc["cc"]
    return env


def run_stage(stage, command, env=None, cwd=None):
    print(f"LDW {stage}: {command[0]}", flush=True)
    try:
        subprocess.run(command, check=True, env=env, cwd=cwd)
    except OSError as exc:
        raise ValueError(f"{stage}: could not start {command[0]}: {exc}") from exc
    except subprocess.CalledProcessError as exc:
        raise ValueError(f"{stage}: exit {exc.returncode}; see command output above") from exc


def build_directory(work, revision, repo, tc, reserve=False):
    def compatible(candidate):
        cache_file = candidate / "CMakeCache.txt"
        if not cache_file.exists():
            return True
        cache = cache_values(cache_file)

        def same_path(key, expected):
            return not expected or (cache.get(key) and Path(cache[key]).resolve() == Path(expected).resolve())

        return (same_path("CMAKE_HOME_DIRECTORY", repo) and
                (not tc["generator"] or cache.get("CMAKE_GENERATOR") == tc["generator"]) and
                same_path("CMAKE_CXX_COMPILER", tc["cxx"]) and
                same_path("CMAKE_MAKE_PROGRAM", tc["make"]) and
                same_path("CMAKE_COMMAND", tc["cmake"]) and
                same_path("CMAKE_PREFIX_PATH", tc["qt_prefix"]))

    if os.name == "nt":
        from ldw_buildpath import compact_directory
        return compact_directory(work, revision, compatible, reserve)
    base = work / "build" / revision
    candidate = base
    suffix = 0
    while not compatible(candidate):
        suffix += 1
        candidate = base.with_name(base.name + f"-recovery-{suffix}")
    return candidate


def configure_args(repo, build, tc):
    args = [tc["cmake"], "-S", str(repo), "-B", str(build),
            "-DCMAKE_PREFIX_PATH=" + tc["qt_prefix"], "-DCMAKE_BUILD_TYPE=Release",
            "-DBUILD_TESTING=ON", "-DBUILD_QTQUICK_P2_SPIKE=ON",
            "-DBUILD_P7_SQLITE_SANDBOX=ON", "-DBUILD_R2_INTER_FONT_TRIAL=OFF"]
    for key, flag in (("generator", "-G"), ("platform", "-A"), ("toolset", "-T")):
        if tc.get(key):
            args += [flag, tc[key]]
    for key, name in (("cxx", "CMAKE_CXX_COMPILER"), ("cc", "CMAKE_C_COMPILER"), ("make", "CMAKE_MAKE_PROGRAM")):
        if tc.get(key):
            args.append(f"-D{name}={tc[key]}")
    return args
