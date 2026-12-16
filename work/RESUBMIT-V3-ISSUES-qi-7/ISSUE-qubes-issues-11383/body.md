### Qubes OS release

R4.3 (qubes-core-admin-client 4.3.36)

### Brief summary

`qvm-backup-restore --verify-only` reports success without warning if a qube's private volume is missing but another file from that qube remains in the backup. This is the verify-only case of #3498.

### Steps to reproduce

In dom0:

1. Create a qube with a firewall rule so its backup contains a second file.
   ```
   qvm-create --label red backup-test
   qvm-firewall backup-test add accept dsthost=192.0.2.1
   ```
2. Back it up:
   ```
   echo test-passphrase > pass
   qvm-backup -p pass -y backup-test.bk backup-test
   ```
3. Copy the backup without the private volume. Use this script because `tar --delete` doesn't work on the concatenated tar streams that qvm-backup writes:
   ```
   cat > drop_private.py <<'EOF'
   import sys, tarfile
   src, dst = sys.argv[1:3]
   with tarfile.open(src, ignore_zeros=True) as old, tarfile.open(dst, "w", format=tarfile.GNU_FORMAT) as new:
       for m in old:
           if "/private.img." not in m.name:
               new.addfile(m, old.extractfile(m))
   EOF
   python3 drop_private.py backup-test.bk backup-test-missing.bk
   ```
4. Verify the copy:
   ```
   qvm-backup-restore --verify-only --passphrase-file pass backup-test-missing.bk; echo "exit code: $?"
   ```

### Expected behavior

Verification fails and names the missing volume.

### Actual behavior

`qubesadmin.backup: -> Done.` and `exit code: 0`, the same as for the complete backup.

### Additional information

In verify-only mode, the restore loop skips each qube before registering its volume handlers, so no check compares the archived files with the volumes in qubes.xml:
https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/backup/restore.py#L2028-L2029
The same check remains on `main`.

If the private volume is the only file of the qube, removing it also removes the directory of that qube, so verification fails.

Workaround: run `tar -tif <backup>` and check for each qube's `private.img.*.enc` entries.

Fix: https://github.com/QubesOS/qubes-core-admin-client/pull/545 checks that all expected volumes were seen during format-4 verify-only.

Full log: [Qubes OS 4.3.2 test run, 14 Dec 2026](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6d22f02cf10a8aab9da89e8ee01d9f491c386f2/proofs/QubesOS__qubes-issues__11383-steps-20261214/README.md).

<details><summary>Decisive lines of the 14 Dec run (tar listings shortened to the qube's files)</summary>

```
$ qvm-backup-restore --verify-only --passphrase-file pass backup-test-missing.bk; echo "exit code: $?"
qubesadmin.backup: -> Done.
exit code: 0
$ qvm-backup-restore --verify-only --passphrase-file pass backup-test.bk; echo "exit code: $?"
qubesadmin.backup: -> Done.
exit code: 0
$ tar -tif backup-test.bk
vm22/private.img.000.enc
vm22/firewall.xml.000.enc
$ tar -tif backup-test-missing.bk
vm22/firewall.xml.000.enc
# a qube without a firewall rule, its private volume dropped the same way
$ qvm-backup-restore --verify-only --passphrase-file pass backup-test2-missing.bk; echo "exit code: $?"
qvm-backup-restore: error: unable to read the qubes backup file backup-test2-missing.bk (2): b'tar: vm23: Not found in archive\ntar: Exiting with failure status due to previous errors\n'
exit code: 1
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.
