# QubesOS/qubes-core-admin#1026: decision

Keep the code of the earlier rework (lane RESUBMIT-CODE-core-admin-w2d), unchanged: it already meets the
15 Dec rules. Written by Claude Opus 5.5 (this lane), 16 Dec 2026.

- PR head read: `08850ae9fd628031bb7f063fcfee0081625cd306` (open, only the codecov comment, no review;
  GitHub snapshot of 16 Dec 05:11 UTC and `git ls-remote` at 06:16 UTC).
- Final branch `fix/paranoid-restore-policy`: `e0c455bb` "Allow reading default templates in paranoid mode
  restore" (policy, +3), then `40d5aff1` "tests: paranoid mode restore with a missing template" (+26). Head
  `40d5aff1c14356ac15a8e92f1452461f0cebbae9`, tree `5adf741151a9fb1be858a96f92f698c48936e01a`, base
  `a9419362`. Fix first, then the test that needs it; tests are not in the fix commit.
- Code written by Claude Fable 5.2 in lane RESUBMIT-CODE-core-admin-w2d on 14 Dec (transcript on aws2,
  /srv/lanes/RESUBMIT-CODE-core-admin-w2d/attempt-*/out.jsonl; that lane's Gemini span wrote no code). The two
  rule lines have one possible form in this file and equal those of the first version.
- Why keep: the owner of the state is `qubes-rpc-policy/85-admin-backup-restore.policy`; the two reads are
  the smallest change; the PR head's other four rules aren't needed for the report and are dropped.
- `git diff --shortstat`: PR head 1 file, +7; final 2 files, +29 (policy +3 and the test +26).
- Not rebased onto main `fb2b66d8` (one line in `qubes/tests/integ/misc.py`; merge clean): see council round 1
  RESPONSES.md.
- Tag: `[bug:high]` (was `[bug:mid]`), to match the maintainers' `P: major` on QubesOS/qubes-issues#8481;
  kind `bug`, no boundary crossed. Title: "Allow reading default templates in paranoid mode restore [bug:high]".
- Checks: CI's lint and four unit modules on main, on the policy commit alone and on both commits (proof page);
  `style-check --kind shape` 0 failures 0 warnings; commit messages 0 failures (one WARN on the option name
  `--ignore-missing`, read as a dash: a false positive).
- No new end-to-end run: the tree is the one the proof page tested.
- Council: RESUBMIT-V3-core-admin-5-PR-1026 round 1 (plan, blocking, answered), round 2 (shape, clean, `ship`,
  tree `5adf7411`). Body: RESUBMIT-V3-core-admin-5-PR-1026-body.
- Owed after the push, not in this item: an in-place correction of our comment on QubesOS/qubes-issues#8481
  (issuecomment-7659648635), which lists the rules of the first version.
