# LDW | Local menu and first owner refresh (171)

Authority: [DEC-038](DECISION_REGISTER.md), [LDW](LDW_DIRECTIVE.md). Follow [current state](../../CONTINUATION_STATE.json). [Run 137 evidence](LDW_NATIVE_VERIFICATION_171.json). No new package, installation, or rebuild required for the current visual delta. Do not mark a different revision good before reviewing it.

Save the following exact UTF-8 LF source as `RENTinMOTION_LIVE.py` in the existing RIM-LDW folder, beside Source and Workspace, not inside Source. It is an optional local-only wrapper around the existing launcher; it inherits the current terminal environment. Launch from the same PowerShell environment used for the successful Qt launch: `python .\RENTinMOTION_LIVE.py`. The wrapper does not build, install or fetch scripts; synchronize and refresh invoke the existing approved launcher. Explicit native rebuild remains available through the [existing instructions](LDW_IMPLEMENTATION_168.md). Do not overwrite an existing custom menu.

SHA-256 of the supplied LF Python file: `8f673d1ad8d2b17e1d1c4824838a8d36ed2e45e9bd7583bad1318ca1d34bb9f8`. Python import and eight focused mocked checks passed (missing workspace refusal, six action mappings, failed rollback stops launch). Native Windows execution is not verified by those checks.

```python
"""Local menu: save beside Source and Workspace in the existing RIM-LDW folder."""
from pathlib import Path
import subprocess
import sys

ACTIONS = {
    '1': ('launch',),
    '2': ('sync',),
    '3': ('refresh',),
    '4': ('mark-good',),
    '5': ('rollback', 'launch'),
    '6': ('diagnostics',),
}


def run_action(root, selection):
    repo, work = root / 'Source', root / 'Workspace'
    launcher = repo / 'tools' / 'ldw.py'
    if not launcher.is_file() or not (work / 'state.json').is_file():
        print('Existing LDW Source and Workspace/state.json required. Nothing changed.')
        return False
    for action in ACTIONS[selection]:
        result = subprocess.run([sys.executable, str(launcher), '--repo', str(repo),
                                 '--workspace', str(work), action], cwd=repo)
        if result.returncode != 0:
            print('Action failed; inspect the output. No automatic retry or rebuild.')
            return False
    return True


def main():
    root = Path(__file__).resolve().parent
    while True:
        print('\nRENTinMOTION | LIVE fictional preview')
        print('1 Launch   2 Synchronize   3 Refresh and launch')
        print('4 Mark current revision good   5 Rollback and launch')
        print('6 Diagnostics   0 Exit')
        try:
            selection = input('Choose: ').strip()
            if selection == '0':
                return
            if selection not in ACTIONS:
                print('Choose a listed option.')
                continue
            if selection == '4' and input('Mark the CURRENT reviewed revision good? [y/N] ').strip().lower() != 'y':
                continue
            run_action(root, selection)
        except (EOFError, KeyboardInterrupt):
            return
        except OSError as exc:
            print('Launcher could not run:', exc)


if __name__ == '__main__':
    main()
```

Close any running app normally. Choose 6 to capture backend, active and good revision plus executable SHA-256 (omit absolute paths from shared output). If active is the reviewed initial baseline and good is unset, choose 4 and confirm. If a good revision already exists, preserve it. Choose 3 to fetch and launch the blue LIVE badge with reset disclosure, capture the actual screen, close normally and choose 6 again. Compare backend and executable hash before/after; active revision should advance. If already on delta A, report that fact and preserve the earlier baseline; do not overwrite good. Stop on mismatch or launcher failure. Delta B is deliberately not published until A is observed: refresh resolves latest main, so prepublishing B would skip the first distinct visual review. After A, exercise the next visual delta and rollback and verify fictional booking/return before LDW closure. No physical acceptance or earned points.
