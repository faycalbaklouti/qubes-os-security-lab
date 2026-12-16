# Facts: QubesOS/qubes-core-admin-client#543 (backup: drop restore-only tags from restored qubes [sec:low])

## Security grounds (first in the body)
- Attacker: whoever controls a backup that the user restores (a crafted or modified backup archive).
- What they control: the backup's qubes.xml, which lists the tags of the qubes in it; in paranoid mode the restore disposable reads it and applies those tags to the restored qubes.
- Boundary: the tag backup-restore-mgmt grants the restore-only Admin API permissions of 85-admin-backup-restore.policy to dom0, such as admin.vm.List for all qubes. A restored qube that keeps it can list all qubes through dom0 after the restore, which the user did not grant.
- Precondition and how common: a restore with --paranoid-mode, the opt-in mode meant for backups the user doesn't trust. Off by default.
- Shown: on bare-metal Qubes OS 4.3.2 with the 4.3.36 client, a paranoid restore of a backup whose qube carried the tag left the restored qube with it, and from that qube `qrexec-client-vm dom0 admin.vm.List` listed all qubes. With the fix the tag was gone and the call was refused.
- Cross-family kind judgement: confirmed [sec:low] (issue QubesOS/qubes-issues#11358 and QubesOS/qubes-core-admin#1032 carry the same tag).

## Symptom
After a paranoid-mode restore, a restored qube can keep the backup-restore-mgmt tag and with it restore-only Admin API permissions, until the next paranoid restore clears the tag.

## Cause
The restore disposable may set tags on the qubes it restores (the policy allows admin.vm.tag.Set for @tag:backup-restore-in-progress). finalize_tags() in dom0 removed backup-restore-in-progress at the end but left backup-restore-mgmt and backup-restore-storage on restored qubes.

## The change
finalize_tags(), which runs in dom0 after the restore disposable exits, reads each restored qube's tag list once (it already did, for the restored-from-backup check) and removes backup-restore-mgmt and backup-restore-storage when present. An ordinary restore makes the same Admin API calls as before. Commits: the fix (passes the unchanged test_060), then the test change (restored1 carries both tags and both are removed; restored2 has neither and gets no removal).

## Why this design
The cleanup belongs in dom0, after the disposable is gone: filtering tags in the restore code would run inside the disposable, the side paranoid mode treats as controlled by the backup. It reuses the class attributes for the two tags and discard(), as clear_old_tags() does at the start of every paranoid restore.

## Verification
- Live, built as shipped, bare metal (16 Dec): Qubes OS 4.3.2, Xen 4.19.6, KSM off. RPMs from release4.3 (v4.3.36) plus the fix commit against the signed stock 4.3.36 (main does not install on R4.3). A backup of two throwaway qubes, one tagged backup-restore-mgmt and one untagged, restored with `qvm-backup-restore --paranoid-mode --auto-close` through a restore disposable whose template has the stock fc44 client. Arms: stock, fix, stock again.
- Results: stock and stock again: the restored tagged qube keeps backup-restore-mgmt, and `qrexec-client-vm dom0 admin.vm.List` from it lists all qubes (first lines "dom0 class=AdminVM state=Running ..."). With the fix: no qube has the tag, and the same call answers "Request refused". The untagged qube gets the same tags (audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-16) and "Request refused" in all arms; every restore exits 0 with "-> Done." (normal-use check).
- Unit tests (this revision, CI image from GitLab's qubesos-ci): test_060_finalize_tags fails on main e0746d6, passes on the branch, fails with the fix reverted.
- CI jobs (pylint, full run-tests with ENABLE_SLOW_TESTS=1) on main and each commit: pylint 10.00/10; run-tests errors only where main has them (test_300_r4_no_space twice: needs a tmpfs mount the container doesn't allow; intermittent Xlib connection resets in qvm_start_daemon tests under xvfb).
- Not covered: a restore with a modified restore disposable; the backup-restore-storage tag left on the storage qube (not a restored qube) is out of this change; main (4.4) is tested by unit tests only, because its packages don't install on R4.3.
- Proof: PROOF_URL

## References
Fixes QubesOS/qubes-issues#11358
Related to QubesOS/qubes-core-admin#1032
