"""Compare configured CTest names to the accepted 150-test baseline (no test execution)."""
import argparse
import json
from pathlib import Path
import re
import subprocess

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("build_dir")
    parser.add_argument("--config", default="Release")
    args = parser.parse_args()
    inventory = Path(__file__).resolve().parent.parent / "docs/qa/BASELINE_TEST_INVENTORY.md"
    names = re.findall(r"^\|\s*\d+\s*\|\s*`([^`]+)`\s*\|", inventory.read_text(encoding="utf-8"), re.M)
    if len(names) != 150 or len(set(names)) != 150:
        raise SystemExit("Expected exactly 150 distinct accepted inventory entries")
    result = subprocess.run(["ctest", "--test-dir", args.build_dir, "-C", args.config, "--show-only=json-v1"], check=True, capture_output=True, text=True, encoding="utf-8")
    actual = [test["name"] for test in json.loads(result.stdout)["tests"]]
    # E2 approved additional cases; original 150 names remain mandatory.
    e2 = {"rental_studio_e2_primary_seed", "rental_studio_e2_primary_refusal", "rental_studio_e2_primary_commands", "rental_studio_e2_primary_native_restart"}
    ldw = {"rental_studio_ldw_native_preview"}
    expected = set(names) | e2 | ldw
    missing = sorted(expected - set(actual))
    extra = sorted(set(actual) - expected)
    if missing or extra or len(actual) != len(set(actual)):
        raise SystemExit(f"CTest inventory mismatch: missing={missing}; unexpected={extra}; duplicate_count={len(actual)-len(set(actual))}")
    print(f"Accepted CTest inventory preserved: 150 baseline + {len(e2)} E2 cases + {len(ldw)} LDW case; {len(actual)} exact names")

if __name__ == "__main__":
    main()
