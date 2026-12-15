Title: qvm-backup-restore: a crafted backup header keeps scrypt busy for hours before the passphrase is checked [bug:low]

### Qubes OS release

Qubes OS 4.3 (`qubes-core-admin-client` `main` `9bd168a0`; the same code is in 4.3.36)

### Brief summary

Split out of #11383.

`qvm-backup-restore` decrypts `backup-header.hmac` with `scrypt dec -f` before anything in the backup is authenticated. The `-f` flag (added for #4683) makes scrypt skip its own CPU and memory checks, so it uses whatever work parameters the unauthenticated file declares. A 207-byte header with `logN=14 r=8 p=2^24` needs only 16 MiB of RAM, but keeps one core busy for hours, in dom0 (or in the restore DisposableVM with `--paranoid-mode`), until the user cancels the restore.

This needs someone who can hand you a backup file or change one stored in a qube or on a USB drive. It's a nuisance only: nothing is decrypted or restored.

### Steps to reproduce

1. Build a forged header (this is what a malicious `backup-header.hmac` would contain):

```
python3 - <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << 24) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
h += os.urandom(32)  # header HMAC, only checked after the key derivation
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
```

2. Decrypt it the way `launch_scrypt()` in `qubesadmin/backup/restore.py` does (`scrypt dec -f`), once with `-f` and once without:

```
echo test | timeout 30 scrypt dec -f --passphrase dev:stdin-once backup-header.hmac /dev/null; echo rc=$?
echo test | timeout 30 scrypt dec --passphrase dev:stdin-once backup-header.hmac /dev/null; echo rc=$?
```

### Expected behavior

`qvm-backup-restore` refuses a header whose declared memory or CPU work is far above anything `qvm-backup` creates, before it starts scrypt, while keeping `-f` for real backups on low-memory restore hosts (#4683).

### Actual behavior

With `-f`, scrypt is still running when `timeout` stops it after 30 s (`rc=124`). Without `-f`, it refuses right away: `scrypt: Decrypting file would take too much CPU time`.

### Additional information

Evidence: a standalone scrypt probe and a unit test, not a full restore of a crafted backup in a live dom0. The steps above were run with scrypt 1.3.2.

The [probe log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11383/scrypt-param-probe.log) shows the same result, and that real backup parameters (`N = 524288; r = 8; p = 2`) still decrypt with `-f` on an 800 MiB restore host:

```text
CPU-only logN=14 r=8 p=2^24, -f (16 MiB RAM)       size=207 -> rc=TIMEOUT t=20.42s still computing after 20s
CPU-only logN=14 r=8 p=2^24, no -f                 size=207 -> rc=1 t=0.0s scrypt: Decrypting file would take too much CPU time
legit, restore host 800 MiB (e.g. paranoid-mode DispVM) -f     -> rc=0 t=3.57s
```

A unit test that calls `BackupRestore._verify_and_decrypt()` on such a header [fails on `main`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11383/v2-regression-base.log) (`scrypt still burning CPU after 20 s`) and [passes with the fix](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11383/v2-regression-v2.log).

Fix: QubesOS/qubes-core-admin-client#545 checks the header's scrypt parameters (at most 4 GiB of memory and `2^32` work) before running scrypt, and adds `--ignore-scrypt-limits` for a backup the user trusts.

Written with AI assistance.
