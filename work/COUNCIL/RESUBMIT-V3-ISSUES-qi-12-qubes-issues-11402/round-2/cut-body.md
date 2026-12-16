### Qubes OS release

R4.3 (qubes-core-admin-client 4.3.36)

### Brief summary

When tar can't extract one of a qube's archives, `qvm-backup-restore` prints the error, then `-> Done.`, and exits 0. The restored qube can lose data, such as its firewall rule. Scripts checking only the exit status miss the failure.

### Steps to reproduce

Run in an empty dom0 directory with [craft545.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/62208869ab45a66dab3aa808c10ffb7f7e4495b7/proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py) copied in, because dom0 has no network. The names `test-qube` and `test-qube-1` must be unused.

1. Create a qube whose firewall has a single `drop` rule, and back it up:
   ```
   qvm-create --class AppVM --label red --prop netvm= test-qube
   qvm-firewall test-qube add drop
   qvm-firewall test-qube del --rule-no 0
   printf 'test-passphrase' > pass
   mkdir bk
   qvm-backup --yes --passphrase-file pass "$PWD/bk" test-qube
   ```
2. Create altered backups in `out/`. Use only `out/tar-error.bk`, whose `firewall.xml` archive is a non-tar file encrypted with the backup passphrase:
   ```
   python3 craft545.py bk/qubes-* pass out
   ```
3. Restore it:
   ```
   echo y | qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk; echo "[exit $?]"
   ```
4. Check the restored firewall:
   ```
   qvm-firewall --raw test-qube-1 list
   ```

### Expected behavior

The restore reports the failure and exits non-zero.

### Actual behavior

The restore reports that it can't extract `firewall.xml.000`, prints `-> Done.` and exits 0. The restored `test-qube-1` has the default `action=accept` rule. In the same run, an unchanged repacked copy restores with `action=drop`.

### Additional information

I think the cause is in [`cleanup_tar2()`](https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L529-L534). It logs the tar error and goes on, so the extraction worker exits 0. `_restore_vm_data()` raises only when that exit code is non-zero. It is the same on main.

QubesOS/qubes-core-admin-client#545 records each failed archive and fails the restore after the remaining archives are done.

The only workaround is to check the restore output for `unable to extract files`.

Script and full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0df49308d428d7f8a8ba243b279ab744cae07a5a/proofs/QubesOS__qubes-issues__11402/README.md

<details><summary>Restore command and decisive output lines</summary>

```
$ echo y | qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk; echo "[exit $?]"
...
test-qube-1: Failed to set firewall
qubesadmin.backup.extract: ERROR: unable to extract files for /root/QubesIncoming/backup#restore/tmpgpa241cr/vm23/firewall.xml.000, tar output:
  tar: This does not look like a tar archive
qubesadmin.backup: -> Done.
[exit 0]
$ qvm-firewall --raw test-qube-1 list
action=accept
```

</details>

Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.
