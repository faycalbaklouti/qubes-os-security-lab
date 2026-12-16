# Facts: QubesOS/qubes-issues#11383 (our own open issue, rewritten in place; kind bug, priority mid)

Title: unchanged: qvm-backup-restore --verify-only passes a backup that is missing a VM volume [bug:mid]
Release line: R4.3 (qubes-core-admin-client 4.3.36). Current upstream main (e0746d6f) still has the same check.
Opening (council): "qvm-backup-restore --verify-only reports success on a backup that lacks a qube's private volume, as long as another file of that qube is still in it. You get no warning that the backup is incomplete." Actual limited to "-> Done." and exit 0 for both backups; the listings and the already-failing control go once into one plain fold under Additional information. Cause and the already-failing case are two separate statements.
What the user sees: backup verification (qvm-backup-restore --verify-only) reports success on a backup from which a qube's private volume is missing, as long as the backup still holds another file of that qube, such as its firewall rules.
Who hits it and when: anyone who checks a backup with verify-only (or "Verify backup integrity" in the restore tool) before relying on it, when a volume archive of a qube is missing from the backup file (damaged or incomplete copy).
Steps (run as written on 14 Dec 2026 in dom0 of a Qubes OS 4.3.2 test install):
1. qvm-create --label red backup-test ; qvm-firewall backup-test add accept dsthost=192.0.2.1   (the firewall rule gives the qube's backup a second file)
2. echo test-passphrase > pass ; qvm-backup -p pass -y backup-test.bk backup-test
3. Save as drop_private.py: import sys, tarfile / src, dst = sys.argv[1:3] / with tarfile.open(src, ignore_zeros=True) as old, tarfile.open(dst, "w", format=tarfile.GNU_FORMAT) as new: / for m in old: / if "/private.img." not in m.name: / new.addfile(m, old.extractfile(m))   (tar --delete doesn't work on the concatenated tar streams qvm-backup writes)
4. python3 drop_private.py backup-test.bk backup-test-missing.bk
5. qvm-backup-restore --verify-only --passphrase-file pass backup-test-missing.bk; echo "exit code: $?"
Afterwards: qvm-remove -f backup-test, delete the files.
Expected: verification fails and names the missing volume.
Actual (observed, decisive lines): "qubesadmin.backup: -> Done." and "exit code: 0", the same as for the complete backup-test.bk (also "-> Done.", "exit code: 0"). tar -tif backup-test.bk lists vm22/private.img.000.enc and vm22/firewall.xml.000.enc; tar -tif backup-test-missing.bk lists only vm22/firewall.xml.000.enc for that qube.
Control (observed in the same run): a qube without a firewall rule has no other file, so dropping its private volume removes its whole directory, and verification already fails: "tar: vm23: Not found in archive", exit code 1.
Cause pointer: in verify-only mode the restore loop skips each qube before it registers handlers for its volumes, and nothing compares the files seen with the volumes listed in qubes.xml: https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/backup/restore.py#L2028-L2029
Workaround: list the backup with tar -tif <backup> and check that each qube's private.img.*.enc entries are there.
Related: QubesOS/qubes-issues#3498 (open, read 16 Dec; title "Improve backup restore and verification to check whether VM data is missing"; it quotes marmarek: verify-only and restore "do not notice if some VM data is completely missing in the archive"). Say plainly that this issue is the verify-only case of #3498. Do not mention #11401 or #11402.
Affected releases: R4.3 (4.3.36 tested); same check on main.
Fix: our open PR https://github.com/QubesOS/qubes-core-admin-client/pull/545 checks that the expected volumes were seen in format-4 verify-only (it also fixes #11401 and #11402). The PR carries the explanation and its test record.
Proof page for this run: PROOF_URL (run.log with the steps, the complete-backup control, both tar listings and the second qube).
Kind: bug (availability of backup data; no security claim). No security paragraph.
Do not write: a "Split on 12 Dec" note.
Disclosure facts: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote the text; nothing was checked by hand.
