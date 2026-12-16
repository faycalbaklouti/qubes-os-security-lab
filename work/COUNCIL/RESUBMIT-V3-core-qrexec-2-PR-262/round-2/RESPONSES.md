# Round 2 (patch) answers, RESUBMIT-V3-core-qrexec-2-PR-262

Critic: GPT 6.3 Astra. Author: Claude Opus 5.5. Shortstat against `main` before this round: 2 files, +68 -6; after: 2 files, +75 -8. The growth is in the test file only (exact exit code and parser reason per case, as the critic asked, and one duplicate import removed); the script is unchanged.

## Blocking

1. "qrexec refused every call" overstates the effect. Fixed in the commit message: "From then on every call that needs the policy is refused until someone fixes the file. A qube can cause this only if a policy allows it to register arguments for any service." Calls from dom0 that don't go through the policy are not claimed.

## Non-blocking

- Duplicate `mock` import: fixed; the local import in `test_api_get_files()` is removed now that the module imports `mock` once. No other line of that test changes.
- The invalid-service test accepted any `SystemExit` and a shared log prefix: fixed; it checks `exc.value.code == 1` and the parser's reason per case ("contains invalid characters" for `u2f.Authenticate+x`, "wrong number of fields" for the empty name).
- Commit 1 cause sentence: rewritten as suggested ("The script uses the service name from the call without checking it. An empty name or one containing "+" produces a rule that the policy parser rejects.").
- Commit 2 subject and body: `tests: check service names in policy.RegisterArgument`; the body states the behaviour; the scaffolding sentence and the "second test fails" sentence are gone.
- Live run: planned with the preservation check of an existing valid file, as round 1 asked.

Results on the new tree `bd0f8992`: fix-only commit 404 passed, both commits 407, black and pylint clean; on `main` plus the tests both invalid cases fail and the valid registration passes.
