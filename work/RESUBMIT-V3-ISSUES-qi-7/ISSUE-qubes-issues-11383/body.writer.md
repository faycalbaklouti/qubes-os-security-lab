Title: qvm-backup-restore --verify-only passes a backup that is missing a VM volume

### Qubes OS release

R4.3 (qubes-core-admin-client 4.3.36)

### Brief summary

`qvm-backup-restore --verify-only` reports success on a backup that lacks a qube's private volume, as long as another file of that qube is still in it. You get no warning that the backup is incomplete. This is the verify-only case of #3498.

### Steps to reproduce

In dom0:

1. Create a qube with a firewall rule. The rule gives the qube's backup a second file.
   ```
   qvm-create --label red backup-test
   qvm-firewall backup-test add accept dsthost=192.0.2.1
   ```
2. Back it up:
   ```
   echo test-passphrase > pass
   qvm-backup -p pass -y backup-test.bk backup-test
   ```
3. Copy the backup without the private volume. `tar --delete` doesn't work on the concatenated tar streams that qvm-backup writes, so use this script:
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

To clean up, run `qvm-remove -f backup-test` and delete the files.

### Expected behavior

Verification fails and names the missing volume.

### Actual behavior

`qubesadmin.backup: -> Done.` and `exit code: 0`, the same as for the complete backup.

### Additional information

In verify-only mode, the restore loop skips each qube before it registers handlers for its volumes. Nothing then compares the files it saw with the volumes listed in qubes.xml:
https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/backup/restore.py#L2028-L2029
Current main still has the same check.

If a qube has no other file in the backup, verification already fails. Dropping its private volume then removes the qube's whole directory from the archive.

Workaround: list the backup with `tar -tif <backup>` and check that each qube's `private.img.*.enc` entries are there.

Fix: https://github.com/QubesOS/qubes-core-admin-client/pull/545 checks that all expected volumes were seen during format-4 verify-only.

I ran the steps on 14 Dec 2026 on a Qubes OS 4.3.2 test install. Full log: PROOF_URL

AI models found this bug, ran the steps and wrote this text. Nobody checked it by hand.

<details><summary>Listings and the qube without a firewall rule</summary>

`tar -tif backup-test.bk` lists `vm22/private.img.000.enc` and `vm22/firewall.xml.000.enc`.

`tar -tif backup-test-missing.bk` lists only `vm22/firewall.xml.000.enc` for that qube.

I also dropped the private volume of a qube with no firewall rule. Verification of that backup fails: `tar: vm23: Not found in archive`, exit code 1.

</details>
