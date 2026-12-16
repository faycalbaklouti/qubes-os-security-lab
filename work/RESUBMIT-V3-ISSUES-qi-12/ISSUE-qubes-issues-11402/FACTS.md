# Facts: QubesOS/qubes-issues#11402 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (new): qvm-backup-restore exits 0 when a qube archive fails to extract [bug:low]
Qubes OS release line: R4.3 (qubes-core-admin-client 4.3.36)

- What the user sees: a qube restored from a backup can come back without part of its data, for example with the default firewall rule instead of the rule in the backup. When tar can't extract one of the qube's archives, `qvm-backup-restore` prints the error but still prints `-> Done.` and exits 0, so scripts that check only the exit status miss it.
- Who hits it: anyone restoring a backup with a damaged or incomplete archive.
- Steps (in an empty directory in dom0, with a copy of craft545.py copied into dom0, because dom0 has no network: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/62208869ab45a66dab3aa808c10ffb7f7e4495b7/proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py ; names `test-qube` and `test-qube-1` must be unused; run as written on 14 Dec on a stock Qubes OS 4.3.2 dom0 in a test install):
  1. Create a qube whose firewall has a single `drop` rule, and back it up:
     qvm-create --class AppVM --label red --prop netvm= test-qube
     qvm-firewall test-qube add drop
     qvm-firewall test-qube del --rule-no 0
     printf 'test-passphrase' > pass
     mkdir bk
     qvm-backup --yes --passphrase-file pass "$PWD/bk" test-qube
  2. Run the script. It writes several altered copies into `out/`; these steps use only `out/tar-error.bk`, whose `firewall.xml` archive is a non-tar file encrypted with the backup passphrase:
     <redacted> craft545.py bk/qubes-* pass out
  3. Restore it: echo y | qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk; echo "[exit $?]"
  4. qvm-firewall --raw test-qube-1 list
- Expected: the restore reports the failure and exits with a non-zero code.
- Actual (observed, exact lines, qube renamed, lines in between cut):
  test-qube-1: Failed to set firewall
  qubesadmin.backup.extract: ERROR: unable to extract files for /root/QubesIncoming/backup#restore/tmpgpa241cr/vm23/firewall.xml.000, tar output:
    tar: This does not look like a tar archive
  qubesadmin.backup: -> Done.
  [exit 0]
  $ qvm-firewall --raw test-qube-1 list
  action=accept
- Control in the same run: restoring an unchanged repacked copy gives `action=drop`.
- Cause: the restore code logs the tar error and goes on, and the extraction worker then exits 0, while `_restore_vm_data()` raises only when the worker's exit code is non-zero: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L529-L534 (`cleanup_tar2()`, 4.3.36; the same on main).
- Fix: our open PR QubesOS/qubes-core-admin-client#545, which records each failed archive and fails the restore after the remaining archives are done.
- Workaround: none; check the restore output for `unable to extract files`.
- Proof page (script and full log of exactly these steps): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0df49308d428d7f8a8ba243b279ab744cae07a5a/proofs/QubesOS__qubes-issues__11402/README.md
- Layout (council round 1): the six template headings only. Actual behavior: the observed result in one or two sentences, with at most one verbatim error line. Additional information: cause pointer, fix link, the one limitation, the proof link, then exactly one plain `<details><summary>...</summary>` fold with the command and the decisive output lines listed under Actual above; no bold summary, no other fold. Use `qube`, never `VM`. Write cross-repository links as owner/repo#N.
- No security-grounds paragraph.
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.
