BLOCKING: none

NON-BLOCKING:
- Smallest fix | Require a trusted tag on the checked-out commit whose signed name matches the requested release, keeping the existing live-build exception. The diff does only that.
- State ownership | `qubes_verify_sources_git()` owns the decision in `eclass/qubes.eclass:5`. Line 17 selects candidates, lines 18–20 filter by signed name, and lines 21–22 check trust and record success. Lines 26–28 retain the existing failure path. No duplicate checks.
- Existing helpers | Searched both eclass versions, all 14 callers listed in `TREE.txt`, and `git-r3.eclass` for tag selection, signature verification and trust checks. The existing verification loop is reused. `git-r3_checkout()` selects the revision but does not authenticate it. The repository has no test fixtures.
- Deletions | None. Both logs show that the moved release tags pass on stock, fail with the fix and pass after reverting it. The installed consumer distinguishes protocol 1.6 from 1.7. These exercise behaviour, not just a guard. No tests were added.
- Scope | A release build with a mismatched commit override now fails, as required to authenticate the actual checkout. Signed and unsigned live builds retain their previous outcomes. Trust levels, defaults, error messages and existing tests are unchanged. The final eclass SHA-256 matches both logs despite their earlier commit label.

CHOICE: n/a

VERDICT: ship
