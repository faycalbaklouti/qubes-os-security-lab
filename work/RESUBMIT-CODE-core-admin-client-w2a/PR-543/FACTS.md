# Facts for QubesOS/qubes-core-admin-client#543

Input for the prose step, not a text to post. Written 15 Dec 2026 by Claude Opus 5.5 from the final diff (commit 4dcd78da, tree 3d2817b9) and the proof folder of this revision. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin-client/pull/543, branch `faycalbaklouti:fix/paranoid-restore-strip-mgmt-tags`, base `main`. One commit replaces the PR's one commit.
- Title today: `backup: drop restore-only tags from restored qubes [bug:mid]`. New title: the commit subject plus the tag, `Drop restore-only tags from restored qubes [sec:low]`. The issue and the companion PR carry the same tag (held judge item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 has the verdict `[sec:low]`; QubesOS/qubes-core-admin#1032 is `[sec:low]`; QubesOS/qubes-issues#11358 still says `[bug:mid]`).
- Issue line in the PR text: `Fixes QubesOS/qubes-issues#11358`, as in the commit. The companion is linked, not required: QubesOS/qubes-core-admin#1032 makes qubesd refuse these tags from any qube but dom0; this change works without it.
- No review and no comment by a person on the PR (snapshot of 15 Dec 14:13 UTC), so no reply goes with the revision.

## Security grounds (first lines of the text, D4.1)

- Who: someone who gives the user a crafted backup, which the user restores with `qvm-backup-restore --paranoid-mode` because they don't trust it. The attacker controls the backup's content, including the tags listed for each qube.
- Boundary: a qube restored from that backup ends up with Admin API rights in dom0 that no restored qube should have. The restore disposable sets the tags the backup lists, so it sets `backup-restore-mgmt`, and `85-admin-backup-restore.policy` then lets the restored qube list every qube (`admin.vm.List`) and create qubes (`admin.vm.Create.*`). Before this change the tag stayed until the next paranoid restore.
- Precondition: a paranoid restore of such a backup. Paranoid mode is opt-in and meant for untrusted backups.
- Shown: on bare-metal Qubes OS 4.3.2 with the signed client 4.3.36, the restored qube kept the tag and listed every qube through `admin.vm.List`. With this change backported to 4.3.36, the tag was gone and the same call returned `Request refused`. The restore disposable ran unmodified code in both arms.
- Not shown: anything beyond listing and creating qubes; a modified restore disposable.

## Facts

- [V] Symptom: after a `--paranoid-mode` restore of a crafted backup, a restored qube keeps `backup-restore-mgmt` and can list all qubes and create qubes through the Admin API, until the next paranoid restore.
- [V] Cause: the restore disposable sets the tags a backup lists on the qubes it restores, and `finalize_tags()`, which runs in dom0 at the end, removed only `backup-restore-in-progress`.
- [V] Change: `finalize_tags()` also removes `backup-restore-mgmt` and `backup-restore-storage` from every qube still marked as being restored. It runs in dom0 after the restore disposable has lost its tag and been killed, so it doesn't depend on what the disposable did, and it works with any qubesd.
- [V, only if the text explains the design] Why here: the session already removes its own tags this way. `clear_old_tags()` removes all three from every qube when a paranoid restore starts (marmarek, cc71dd5). A skip of the tag in the client's restore loop would run inside the restore disposable, which this mode treats as possibly controlled by the backup.
- [V, one clause] The companion QubesOS/qubes-core-admin#1032 makes qubesd refuse these tags from qubes other than dom0. With both, the removals here find nothing.
- [V, the limit that changes the merge decision] dom0 removes the tags when the restore ends, failed restores included. Until then a restored qube that the user starts runs with them; in the default paranoid mode the restore ends when the user closes the restore window.
- [F or P] If dom0's `qvm-backup-restore` is killed, the tags stay until the next paranoid restore removes them in `clear_old_tags()`.
- [V] Verification: live on bare-metal Qubes OS 4.3.2 as a 4.3 backport (the commit cherry-picked onto the 4.3.36 client, built as RPMs with the repository's spec), against the signed 4.3.36, with one backup made from a qube tagged `backup-restore-mgmt`. Both restores exited 0; the stock client left the tag and the restored qube could list all qubes; with the change the tag was gone and the call was refused. The restore of that backup also served as the normal-use check: the restored qube kept its other tags.
- [V] The one untested case a reviewer would assume was tested: a restore with a modified restore disposable.
- [V] Proof link: PROOF_URL (the judge publishes `proof-for-publish/QubesOS__qubes-core-admin-client__543-r2/` and puts its README permalink here).
- [F] The table of the live run (proof README): restore exit 0 / exit 0; tags of the restored qube with and without `backup-restore-mgmt`; `admin.vm.List` allowed (lists `dom0 class=AdminVM ...`) / `Request refused`.
- [F] Unit test in `TC_00_RestoreInDispVM`: test_060_finalize_tags now expects the two removals. It changes because the behaviour it tests, which tags `finalize_tags()` removes, is the bug. It fails on main with only the test changed, passes on the commit, and fails with `dispvm.py` reverted. CI's commands in the CI image GitLab uses: the module passes (17 tests), pylint 10.00/10, the full suite 893 tests with the same 2 errors as main (test_300_r4_no_space, a `sudo mount` in the container).
- [F] Release 4.3 is affected (shown on 4.3.36), and the commit applies to `release4.3` without conflict.
- [P] Not tried: the `main` build live (it needs a 4.4 dom0); a backup without the tag restored live.
- [X] Lab qube names, lane names, the earlier failed attempts (memory of the restore disposable), KSM and host details beyond the release.

## What changed in this revision

- `qubesadmin/backup/dispvm.py`: nothing; the lines are the posted ones.
- `qubesadmin/tests/backup/dispvm.py`: restored1's tag listing no longer shows `backup-restore-mgmt`, which the code has removed before it lists the tags; both qubes' new Remove calls are one loop each. 6 added lines instead of 11.
- Commit message: no `backup:` prefix, no `Co-authored-by` trailer, no claim about the order of the removals.
- Base: current `main` e0746d6 (with the pylint fix 38dc70d) instead of 9bd168a.
- `git diff --shortstat` against the base: 15 insertions and 1 deletion before, 11 insertions and 1 deletion after.

## Not in this PR (for the judge, not for the text)

- The client-side skip of `backup-restore-` in the restore and clone tag loops, which #1032 needs so that a refused tag doesn't stop a paranoid restore. The #1032 revision's queue item asks for it as a client PR of its own; it is described in TRACKER-NOTE-client-restore-backup-restore-tags.md and not written.

## Models, for the disclosure line (from RESUBMIT-ATTRIB/attribution.json and this lane's records)

- Finding: Claude Opus 5.5 and Gemini 4 Neon (lane EXP-U23).
- Verification: Claude Opus 5.5 (the live run of 12 Dec, lane L1; unit arms and CI of this revision, this lane); Gemini 4 Carbon (the hostile review of 30 Nov).
- Patch: Claude Opus 5.5 (the `dispvm.py` lines of the posted commit; the test change and the commit message of this revision).
- Review: Gemini 4 Carbon and Claude Opus 5.5 (reviews of the posted branch); GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (this revision's council rounds).
- Text: to be written by the prose step.
