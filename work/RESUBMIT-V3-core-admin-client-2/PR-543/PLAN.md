# PR 543 (QubesOS/qubes-core-admin-client): plan for the revision

Writer: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2), 16 Dec 2026.

## Problem

In a paranoid-mode restore the restore disposable may set tags on the qubes it restores, so a backup can leave a restored qube with `backup-restore-mgmt`, which keeps the restore-only Admin API permissions of 85-admin-backup-restore.policy (admin.vm.List of all qubes, admin.vm.Create.*) after the restore. The PR (head 8df821b6, one commit, 15+/1-) makes finalize_tags() discard `backup-restore-mgmt` and `backup-restore-storage` from every restored qube. QubesOS/qubes-issues#11358; companion QubesOS/qubes-core-admin#1032.

Security grounds (cross-family kind verdict "confirmed [sec:low]"): attacker = whoever controls a backup the user restores; the restore disposable applies the tags the backup lists, and `backup-restore-mgmt` grants restore-only Admin API calls to dom0; precondition: a restore with `--paranoid-mode`, the opt-in mode meant for untrusted backups; shown on Qubes OS 4.3.2 with the 4.3.36 client: the restored qube kept the tag and listed all qubes with admin.vm.List, and with the fix the call was refused.

## Code: keep

Owner: `RestoreInDisposableVM.finalize_tags()` in dom0, which runs from run()'s finally block after the disposable is gone, so it works whatever the disposable did. It removes the tags with `discard()`, the call marmarek's `clear_old_tags()` already uses for the same tags at the start of every paranoid restore. Not chosen: skipping `backup-restore-*` tags in restore.py's tag loop, which runs inside the restore disposable, the side paranoid mode treats as controlled by the backup. dispvm.py stays byte-identical to the posted commit.

## Commits (tests in their own commit)

The fix adds two admin.vm.tag.Remove calls per restored qube, and test_060_finalize_tags pins every Admin API call, so the fix commit can't pass the suite without that test's new expectations: the fix commit adds only those (both qubes answer "tag not found") and its message says so. The second commit adds the bug case: restored1 carries `backup-restore-mgmt` and finalize_tags() removes it. Rebased on main e0746d6 (old base fails CI pylint; main has not touched these files). No tool co-author trailer.

Options for the layout: (1) the above; (2) one commit with code and tests (breaks the separate-tests rule); (3) a conditional removal so the old test passes unchanged (changes the posted code and its proof only to fit a commit layout, and adds a tag lookup per qube). Preference: (1).

## Text

Title: `backup: drop restore-only tags from restored qubes [sec:low]` (was [bug:mid]; issue #11358 and QubesOS/qubes-core-admin#1032 carry [sec:low]). Visible: the four security grounds first, then the cause and the change in two or three sentences. Testing fold: the live paranoid restore on Qubes OS 4.3.2 (stock 4.3.36 vs 4.3.36 with this commit, same backup whose qubes.xml carries the tag), the unit-test arms and CI on each commit, what was not tried (a restore with a modified restore disposable), proof link. The old body's "Not tried: a backup whose qubes.xml already carries the tag" was wrong: that is the backup the run used. Trailer: `Fixes QubesOS/qubes-issues#11358`, `Related to QubesOS/qubes-core-admin#1032`, the disclosure sentence.

## Proof

No new live run: the shipped code (dispvm.py) is unchanged. New proof page: the corrected scope, the per-commit CI and three-arm unit runs from this lane, and a link to the 12 Dec raw logs.
## Decision after round 1 (council: GPT 6.3 Astra)

Option 3, the critic's choice: finalize_tags() reads the tag list once (it already did, for the restored-from-backup- check), discards only the two restore-only tags present in it, and reuses the list for the existing check. An ordinary restore makes the same Admin API calls as on main, and the fix commit passes the unchanged test_060, so the test change is its own commit (restored1 carries both tags and both are removed; restored2 has neither). Because the code changed, a new live run: the 4.3.36 backport built as RPMs, installed on a Qubes OS 4.3.2 dom0, paranoid-mode restore of a backup with one tagged and one untagged qube, stock, fixed, stock again. Branch r543: 2 commits, 12+/2- against main (posted: 15+/1-).
