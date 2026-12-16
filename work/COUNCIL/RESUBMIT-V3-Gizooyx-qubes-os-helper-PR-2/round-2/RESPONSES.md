# Round 2 responses (patch), RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (1 blocking, 10 non-blocking). Evidence files are in the lane dir on the lab host, `RESUBMIT-V3-Gizooyx-qubes-os-helper/PR-2/evidence/`.

`git diff --shortstat main` before this round (tree 822074b7): 2 files changed, 73 insertions(+), 7 deletions(-). After it (tree d4677e2d): 3 files changed, 74 insertions(+), 8 deletions(-). The one added branch is the blocking point below; the docstrings were cut at the same time, so the changed non-test lines went from 28 to 29.

## Blocking

1. The name filter hides usable local formulas. **Accepted, fixed with a new branch, after reproducing the failure** (C3.8 b). `local-list-check.out`: over a scratch folder holding the formulas `_foo` and `local-formula`, `main` lists both and the round-1 tree lists only `local-formula`. `detect_formulas()` now keeps the stock parsing line and filters only with `untrusted=True`, which the one remote caller, `_run_detect()` in `tabs/salt_formulas.py`, passes. The check stays in `core.py`. The formula test asserts both paths: the list from a qube drops `_grains`, `_modules` and `top.sls`, and the default list keeps all four names. The partial revert "formula-names" (the filter switched off) fails that test (`arms.out`). The live run is repeated with a check of the local list.

## Non-blocking

1. Shared extraction, literal selection, no extra wildcard flag or name validator. **Agreed**, no change.
2. Keep the fail-closed check and the allow-list, and state the hard-linked folder change in the fix commit. **Accepted**: the fix commit now says "so a folder holding hard-linked files is now refused too".
3. Omitting the owner and permission flags is accepted, but say what stays unchanged before closing #1. **Accepted**: FACTS.md puts one visible clause on it (copied formula files keep their owner and mode bits as before, and only root can enter `/srv/salt`), so `Fixes #1` doesn't promise more than the change does.
4. Tests and commit split. **Agreed**, no change.
5. Rename `l` and wrap the long test lines. **Partly moot, partly rejected.** The comprehension line is the stock line again, so its E741 is the one already on `main`. The four new test lines over 100 columns stay: the test file already has 11 such lines, and black already fails on `main` (160 changed lines in the tests), so the owner runs no formatter and the new lines match the file (C2.2).
6. Fix commit opening. **Accepted**: it now opens with "A compromised qube could write files into dom0 that the user didn't ask for."
7. Pipeline explanation. **Accepted**, shorter and split: "Under pipefail it read a failed listing as "no symlink", and tar then extracted the link. A truncated archive makes the listing fail, and so does a long one once grep has matched and tar gets SIGPIPE."
8. Hard-link explanation. **Accepted**: "Sending the folder to a qube then sends that file."
9. Formula explanation. **Accepted** with the narrower scope: "Accept only plain formula names from a qube. The list of formulas already in /srv/salt stays as it was."
10. Test commit message. **Accepted**: the sentence about the fixtures is gone; the message now says what the formula case checks.

The style checker's warnings on the round-1 texts (a sentence with two parentheticals, two semicolons, two possessives, 32 changed non-test lines) are fixed: 0 warnings on both commit messages and on the branch, 29 changed non-test lines.
