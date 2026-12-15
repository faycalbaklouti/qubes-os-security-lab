qvm-backup-restore --verify-only passes a backup that is missing a VM volume [bug:mid]

Split on 12 Dec: the unbounded scrypt work is now #11401 and the swallowed inner `tar` errors are #11402. QubesOS/qubes-core-admin-client#545 fixes all three. It also bounds the decompressed `qubes.xml` read, which isn't filed on its own because that file is only read after its HMAC is checked.

### Qubes OS release

Qubes OS 4.3 (`qubes-core-admin-client` `main` `9bd168a0`)

### Brief summary

`qvm-backup-restore --verify-only` on a format-4 backup exits 0 when a VM volume listed in the backup's `qubes.xml` is missing from the archive. In verify-only mode, each archive that is present gets its HMAC checked and is then deleted, but nothing compares the archives seen with the volumes the metadata lists. Related to #3498.

### Steps to reproduce

1. Back up a qube that has a firewall rule (so its directory still has other files in the backup).
2. Make a copy of the backup without `vmN/private.img.000.enc` (for example with `tar --delete`).
3. Run `qvm-backup-restore --verify-only` on the copy.

### Expected behavior

Verification fails and names the missing volume.

### Actual behavior

It prints `-> Done.` and exits 0, the same as for the complete backup.

### Additional information

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/545 (full `qubes-core-admin-client` suite `892/892` with `ENABLE_SLOW_TESTS=1` and `pylint 10.00/10`, in a container).

Bare-metal run on Qubes OS 4.3.2, `qvm-backup-restore --verify-only` on an honest backup and on one with `vm8/private.img` removed. The PR targets `main`, which has moved past the installed 4.3.36 client, so its changed lines were hand-ported onto 4.3.36 (the `main`-only `max_size` and `extract_error` context was left out); this tests that port, not the exact PR head.

```
stock, honest backup:              qubesadmin.backup: -> Done.   exit code: 0
stock, missing private volume:     qubesadmin.backup: -> Done.   exit code: 0
PR,    honest backup:              qubesadmin.backup: -> Done.   exit code: 0
PR,    missing private volume:     qvm-backup-restore: error: Backup is missing expected files: vm8/private.img   exit code: 1
PR,    real restore (--rename-conflicting): restored as bmf5bak-1, exit code 0, firewall rule restored,
       marker sha256 aefb4d80...7c66c4 identical to the original
```

If the whole `vm8/` directory is missing, stock already fails with `tar: vm8: Not found in archive`.

Full output of the bare-metal run (verbatim; only lab host names removed):

<details><summary>Bare-metal run, Qubes OS 4.3.2: verbatim output (stock and hand-ported PR)</summary>

```text
=== APPENDIX G: backup verify-only (#545): stock and hand-ported PR ===

--- run545-prefix.log ---
=== run545 prefix 2026-12-12T03:20:43Z python3-qubesadmin-4.3.36-1.fc41.noarch
269a376779a1ea5544102968a21cd6a1b6b15bef0fd78976d1b927dbb402b40b  /usr/lib/python3.13/site-packages/qubesadmin/backup/__init__.py
f5ad6d0f8a0b9bd84a57aa9c809d121778f186b9d6f0d27b7ab5ca4a67e101e8  /usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py
3c98aeab746d9eb1771c1b2129b225e650d95f832e88d4c6750d2b0f165d42e8  /usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956  /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
ed9e8388e9304507afed9d878afc30b1d5d451a4da2fc968bbfa4a152ec5e127  /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_backup_restore.py
stock: /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
stock: /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_backup_restore.py
--- qvm-backup-restore --verify-only on honest backup
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying bmf5bak...
qubesadmin.backup: Extracting data: 72.5 MiB to restore
The following VMs are included in the backup:
---------+-------+----------------+-------+-------+
    name |  type |       template | netvm | label |
---------+-------+----------------+-------+-------+
 bmf5bak | AppVM | fedora-44-xfce |     - |   red |
qubesadmin.backup: -> Done.
exit code: 0  elapsed_ms=9307
--- qvm-backup-restore --verify-only on missing-private-volume backup
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying bmf5bak...
qubesadmin.backup: Extracting data: 72.5 MiB to restore
The following VMs are included in the backup:
---------+-------+----------------+-------+-------+
    name |  type |       template | netvm | label |
---------+-------+----------------+-------+-------+
 bmf5bak | AppVM | fedora-44-xfce |     - |   red |
qubesadmin.backup: -> Done.
exit code: 0  elapsed_ms=7220

--- run545-postfix.log ---
=== run545 postfix 2026-12-12T03:21:09Z python3-qubesadmin-4.3.36-1.fc41.noarch
22c61231826787c084e594acc08efe6df0ae47d32edd9eb2d83b9d55ff9b419d  /usr/lib/python3.13/site-packages/qubesadmin/backup/__init__.py
1a9ac88dfe6b2a422e7875a0dd9b932a5e0c362b166f18604c5a336a13538041  /usr/lib/python3.13/site-packages/qubesadmin/backup/core3.py
7bc7a9e8dfa9ff38da4fa0f5f91801bdc8f87d86b4125bf9c956e17f3e9670b4  /usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py
3ecaf217606f3e298d133f91aea4a4502443ba80cba0917c295a1eddfbadfa2b  /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
9b96337079eb6c0d4c76a716bf1352801929bddbe742803fe326ef87d0f9ab8b  /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_backup_restore.py
bind-mounted: /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
bind-mounted: /usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_backup_restore.py
--- qvm-backup-restore --verify-only on honest backup
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying bmf5bak...
qubesadmin.backup: Extracting data: 72.5 MiB to restore
The following VMs are included in the backup:
---------+-------+----------------+-------+-------+
    name |  type |       template | netvm | label |
---------+-------+----------------+-------+-------+
 bmf5bak | AppVM | fedora-44-xfce |     - |   red |
qubesadmin.backup: -> Done.
exit code: 0  elapsed_ms=9298
--- qvm-backup-restore --verify-only on missing-private-volume backup
app: Checking backup content...
app: The above VM archive(s) will be verified.
app: Existing VMs will NOT be removed or altered.
qubesadmin.backup: -> Verifying bmf5bak...
qubesadmin.backup: Extracting data: 72.5 MiB to restore
The following VMs are included in the backup:
---------+-------+----------------+-------+-------+
    name |  type |       template | netvm | label |
---------+-------+----------------+-------+-------+
 bmf5bak | AppVM | fedora-44-xfce |     - |   red |
qvm-backup-restore: error: Backup is missing expected files: vm8/private.img
exit code: 1  elapsed_ms=7242
--- post-fix real restore round trip of the honest backup (--rename-conflicting)
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring bmf5bak...
qubesadmin.backup: Extracting data: 72.5 MiB to restore
The following VMs are included in the backup:
---------+-------+----------------+-------+-------+
    name |  type |       template | netvm | label |
---------+-------+----------------+-------+-------+
 bmf5bak | AppVM | fedora-44-xfce |     - |   red | <-- Will be renamed to 'bmf5bak-1'
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0 elapsed_ms=18371
bmf5bak|AppVM|fedora-44-xfce
bmf5bak-1|AppVM|fedora-44-xfce
restored as: bmf5bak-1
1   accept  192.0.2.1/32  tcp       443      -               -          -       -
aefb4d80d28646b538c9b9fd4356ddb48a7a5ab4cc44f29784a48d2a827c66c4  /home/user/marker.bin
(original marker sha256 aefb4d80d28646b538c9b9fd4356ddb48a7a5ab4cc44f29784a48d2a827c66c4)
removed bmf5bak-1
```

(Excerpt: lines before `=== APPENDIX G` and lines from `=== APPENDIX H` on are omitted here; they are in the full file.)

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/66-baremetal-open-prs-live-verify-2026-12-12.txt

</details>

Written with AI assistance.
