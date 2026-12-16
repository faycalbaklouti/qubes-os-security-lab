# Round 2 (patch) responses, author Claude Opus 5.5

`git diff --shortstat origin/main` before and after this round: `1 file changed, 1 insertion(+)` both times. Tree `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4` unchanged. Only the commit message changed.

## BLOCKING

1. "Add a separate integration test commit for `qvc.Webcam+dev-video1`." Rejected, with the maintainers' practice as evidence (the council skill: "where critics disagree, the evidence of maintainers' preference decides"). In `git log origin/main`, 37 non-merge commits touch `sender/`, `core3ext/` or `qubes-rpc/`. None of them touches `tests/`. That includes marmarek's own argument-parsing commits in this function, `46c51db` "Simplify arg parsing" and `4dcf565` (which added this very check), and the merged contributor fix `6d8b3cd` "fix: allow single-letter qube names", a validation fix of the same size as this one. In this repository, tests in `tests/qvctests/integ.py` are end-to-end checks of whole features (screen share, webcam, qvm-device), not per-guard regressions. A new test there also runs per template in openQA, so it adds review and CI cost the maintainers didn't ask for. It also couldn't get the three-arm record of C4.2 without a full openQA-style run that this lane would be adding only for the test. The observable behaviour was shown end to end instead, with the same policy and camera on both sides: exit 124 and 1,073,733,632 bytes with the stock sender, and exit 1, 0 bytes and the sender's own error message with the change. If a maintainer asks for a test, it goes in its own commit. Recorded in DECISION.md.

## NON-BLOCKING

2. DECISION.md named `e19dc01`. Fixed: it names the final commit. The message keeps the round-1 wording without the QubesDB claim.
3. "on this same tree" overstates the 12 Dec proof. Accepted. DECISION.md and FACTS.md now say the 12 Dec test used `release4.3` with the same change to `sender/webcam.py`, and they name the `sender/service.py` and receiver differences.
4. "meant the sender to refuse" (S3, W4). Accepted. It now reads "Commit 4dcf565 says only dev-video0 is supported and others refused.", which matches that commit's "Currently support only one value: "dev-video0" and refuse others."
5. Keep the `webcam:` prefix; shorten the comparison. Both accepted: the prefix stays (`69a1bcb`), and the comparison is now "Exit there, as for other invalid arguments."
6. Keep `sys.exit(1)` right after the diagnostic, with no wrapper, helper or detach change. Agreed, unchanged.
7. Keep `[bug:low]` with no security claim. Agreed.
