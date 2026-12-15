### Qubes OS release

R4.3 (`qubes-core-admin-client` 4.3.36)

### Brief summary

Backup verification reports success when a qube's private volume is missing, as long as the backup still holds another file of that qube, such as its firewall rules. This is the verify-only case of #3498.

### Steps to reproduce

1. In dom0, create a throwaway qube and give it a firewall rule, so that its backup holds a second file:

   ```sh
   qvm-create --label red backup-test
   qvm-firewall backup-test add accept dsthost=192.0.2.1
   ```

2. Back it up with a passphrase file:

   ```sh
   echo test-passphrase > pass
   qvm-backup -p pass -y backup-test.bk backup-test
   ```

3. Save this script as `drop_private.py`. It writes a copy of a backup without the private volume:

   ```python
   import sys, tarfile
   src, dst = sys.argv[1:3]
   with tarfile.open(src, ignore_zeros=True) as old, tarfile.open(dst, "w", format=tarfile.GNU_FORMAT) as new:
       for m in old:
           if "/private.img." not in m.name:
               new.addfile(m, old.extractfile(m))
   ```

4. Run the script:

   ```sh
   python3 drop_private.py backup-test.bk backup-test-missing.bk
   ```

5. Verify the copy:

   ```sh
   qvm-backup-restore --verify-only --passphrase-file pass backup-test-missing.bk; echo "exit code: $?"
   ```

### Expected behavior

Verification fails and names the missing volume.

### Actual behavior

`qvm-backup-restore` prints `qubesadmin.backup: -> Done.` and exits 0, the same as for the complete backup.

### Additional information

In verify-only mode, `qvm-backup-restore` checks each file it finds in the backup. It doesn't check that every volume listed in `qubes.xml` is there. If removing the private volume leaves no files for that qube, verification already fails with `Not found in archive`.

Fix: QubesOS/qubes-core-admin-client#545.

<details><summary>Steps 1 to 5 and two controls on a Qubes OS 4.3.2 test install in a VM, qubes-core-admin-client 4.3.36-1.fc41 (14 Dec 2026)</summary>

[Record of this run](PROOF_URL), with the raw log.

```text
######## steps as written in the issue

$ qvm-create --label red backup-test

$ qvm-firewall backup-test add accept dsthost=192.0.2.1

$ echo test-passphrase > pass

$ qvm-backup -p pass -y backup-test.bk backup-test
(progress line left out)
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
      backup-test |           VM |      4.0 KiB |
------------------+--------------+--------------+
      Total size: |                     4.0 KiB |
------------------+--------------+--------------+
(list of qubes not selected left out)
$ python3 drop_private.py backup-test.bk backup-test-missing.bk

$ qvm-backup-restore --verify-only --passphrase-file pass backup-test-missing.bk; echo "exit code: $?"
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying backup-test...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

-------------+-------+----------------+-----------+-------+
        name |  type |       template |     netvm | label |
-------------+-------+----------------+-----------+-------+
 backup-test | AppVM | fedora-44-xfce | (default) |   red |

qubesadmin.backup: -> Done.
exit code: 0

######## control: the complete backup

$ qvm-backup-restore --verify-only --passphrase-file pass backup-test.bk; echo "exit code: $?"
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying backup-test...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
The following VMs are included in the backup:

-------------+-------+----------------+-----------+-------+
        name |  type |       template |     netvm | label |
-------------+-------+----------------+-----------+-------+
 backup-test | AppVM | fedora-44-xfce | (default) |   red |

qubesadmin.backup: -> Done.
exit code: 0

######## what the two files hold

$ tar -tif backup-test.bk
backup-header
backup-header.hmac
qubes.xml.000.enc
vm22/private.img.000.enc
vm22/firewall.xml.000.enc

$ tar -tif backup-test-missing.bk
backup-header
backup-header.hmac
qubes.xml.000.enc
vm22/firewall.xml.000.enc

######## a qube without a firewall rule: its whole directory goes with the private volume

$ qvm-create --label red backup-test2

$ qvm-backup -p pass -y backup-test2.bk backup-test2
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
     backup-test2 |           VM |            0 |
------------------+--------------+--------------+
      Total size: |                           0 |
------------------+--------------+--------------+
(list of qubes not selected left out)
$ python3 drop_private.py backup-test2.bk backup-test2-missing.bk

$ tar -tif backup-test2.bk
backup-header
backup-header.hmac
qubes.xml.000.enc
vm23/private.img.000.enc

$ tar -tif backup-test2-missing.bk
backup-header
backup-header.hmac
qubes.xml.000.enc

$ qvm-backup-restore --verify-only --passphrase-file pass backup-test2-missing.bk; echo "exit code: $?"
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying backup-test2...
qubesadmin.backup: Extracting data: 0 to restore
The following VMs are included in the backup:

--------------+-------+----------------+-----------+-------+
         name |  type |       template |     netvm | label |
--------------+-------+----------------+-----------+-------+
 backup-test2 | AppVM | fedora-44-xfce | (default) |   red |

qvm-backup-restore: error: unable to read the qubes backup file backup-test2-missing.bk (2): b'tar: vm23: Not found in archive\ntar: Exiting with failure status due to previous errors\n'
exit code: 1
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
