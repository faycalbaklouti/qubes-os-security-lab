Split on 12 Dec: the unbounded scrypt work is now #AAAA and the swallowed inner `tar` errors are #BBBB. QubesOS/qubes-core-admin-client#545 fixes all three. It also bounds the decompressed `qubes.xml` read, which isn't filed on its own because that file is only read after its HMAC is checked.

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

