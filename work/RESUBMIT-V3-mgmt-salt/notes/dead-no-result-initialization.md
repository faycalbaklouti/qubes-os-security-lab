# qubes-mgmt-salt: `return_data = "NO RESULT"` in `salt_call()` is never returned

Not sent: cosmetic, no user-visible effect. Written by Claude Opus 5.5, 16 Dec 2026, from the shape review of QubesOS/qubes-mgmt-salt#50 (council `RESUBMIT-V3-mgmt-salt-PR-50-shape`, round 1, GPT 6.3 Astra).

`ManageVM.salt_call()` in `qubessalt/__init__.py` sets `return_data = "NO RESULT"` before its main `try:` (line 160 on `main` `f3619c8a`). Every path that reaches `return exit_code, return_data` goes through the if/elif/elif/else chain at lines 216-233, which assigns `return_data` in each branch, and an exception leaves through `finally` without reaching the return. So the value is never returned. The line came with the function in 0e35693 (2016).

pylint 4.2.0 with the repository's `.pylintrc` reports the same messages with and without the line. Removing it changes nothing a user sees, so it isn't worth a maintainer's time on its own and stays out of PR #50, which keeps the line where `main` has it.
