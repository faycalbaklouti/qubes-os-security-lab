# Responses, round 1 (plan), PR 543

BLOCKING
1. Test changes in the fix commit; option 3 dismissed on a false premise. Accepted, fixed in the owner. My premise was wrong: finalize_tags() already lists the tags (admin.vm.tag.List) for the restored-from-backup- check. The fix now reads that listing once, discards only the two restore-only tags present in it, and reuses it for the existing check. An ordinary restore makes the same Admin API calls as on main (no extra Remove requests, #499), and the fix commit passes the unchanged test_060, so the tests go in a separate commit. Cost: a new live run (point 3).
2. Fixture for the storage tag. Accepted: restored1 lists both restore-only tags and expects both removals; restored2 lists neither and expects no removal; the date and progress-marker checks stay.
3. No new live run. Accepted, since the code changes: the revised fix is built as the 4.3 package it ships as (release4.3 v4.3.36 plus the commit, RPM), installed on a Qubes OS 4.3.2 dom0 and run before (stock) and after on a paranoid-mode restore of a backup whose qube carries backup-restore-mgmt, plus an ordinary paranoid restore of an untagged qube as the normal-use check. The 12 Dec logs stay as history of the earlier implementation.
4. Folds and grounds. Accepted: bold Testing and verification spoiler first, then plain folds with decisive lines; the visible grounds keep only the demonstrated effect.

NON-BLOCKING
- Cleanup stays in dom0, reusing self.dispvm_tag, self.storage_tag and discard(). Accepted, kept.
- "works whatever the disposable did" overstated. Accepted: dropped; the plan says dom0 removes the tags from qubes still marked as being restored.
- Docstring wording. Accepted in substance: "Also remove restore-only tags that the DisposableVM may have set on a restored VM." The file's own terms (DisposableVM, VM) stay.
- Grounds wording. Accepted: the lead says an attacker who controls a backup can leave a restored qube able to list all qubes through dom0 after a paranoid-mode restore (opt-in); creation permissions stay out of the demonstrated result.
- No diff narration. Accepted.
- Rebase on main, CI per commit. Accepted; already run for the old layout, rerun for the new commits. Signing is the judge's.
- Old qubes.xml statement. Accepted: the spoiler says what the backup contained; no editing history.
- Fixes vs Requires/Related. This change alone removes the tags on any qubesd, which is #11358's expected result, so `Fixes QubesOS/qubes-issues#11358`; QubesOS/qubes-core-admin#1032 is independent: `Related to`.
