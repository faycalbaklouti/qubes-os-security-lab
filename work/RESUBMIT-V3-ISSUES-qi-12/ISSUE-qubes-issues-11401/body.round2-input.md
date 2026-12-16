### Qubes OS release

4.3.2 (qubes-core-admin-client 4.3.36)

### Brief summary

Verifying or restoring a backup whose header declares a very high scrypt cost keeps one dom0 CPU core busy at "Checking backup content..." for minutes, and only then does the tool reject the header as corrupted. The scrypt cost comes from the backup file itself, so whoever last wrote the file, for example in a qube or on a USB drive, sets how long the user waits. Only CPU time is lost: nothing is decrypted or restored.

### Steps to reproduce

In an empty directory in dom0:

1. Create a backup that holds only a plain header and a `backup-header.hmac` whose scrypt parameters are `logN=14 r=8 p=2^14`:

```
echo version=4 > backup-header
python3 - <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << 14) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
tar -cf backup.tar backup-header backup-header.hmac
echo test > passphrase
```

2. Verify it:

```
time qvm-backup-restore --verify-only --passphrase-file passphrase backup.tar
```

3. For comparison, run scrypt with its default limits on the same file:

```
scrypt dec --passphrase file:passphrase backup-header.hmac /dev/null; echo rc=$?
```

### Expected behavior

The tool rejects such a header right away, as scrypt itself does in step 3.

### Actual behavior

Step 2 keeps one CPU core busy for 5m34.614s and then fails with `qvm-backup-restore: error: Corrupted backup header (hmac verification failed). Is the password correct?`. Step 3 refuses the same file at once.

### Additional information

The restore tool starts scrypt with `-f`, also for the header check: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/backup/restore.py#L316 (same on main). `-f` turns off the limits that refuse the file in step 3. It was added for #4683 so restores work on slower hardware than the backup was made on, so it can't simply be dropped.

QubesOS/qubes-core-admin-client#545 fixes this by checking the header's scrypt parameters before running scrypt. It also covers #11383 and #11402.

I tested this with `--verify-only` on a local file in dom0, not a full restore or a backup read from a qube.

Script and raw log of exactly these steps: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d881b5025a354f1b82a12e9e132227469ff2bd6c/proofs/QubesOS__qubes-issues__11401/README.md

<details><summary>Decisive lines from the log</summary>

```
$ time qvm-backup-restore --verify-only --passphrase-file passphrase backup.tar
app: Checking backup content...
qvm-backup-restore: error: Corrupted backup header (hmac verification failed). Is the password correct?
real	5m34.614s
user	5m31.696s
$ scrypt dec --passphrase file:passphrase backup-header.hmac /dev/null; echo rc=$?
scrypt: Decrypting file would take too much CPU time
rc=1
```

</details>

Written with AI assistance: AI models found the bug, ran the steps in dom0 of a bare-metal Qubes OS 4.3.2 system and wrote this report, with nothing checked by hand.
