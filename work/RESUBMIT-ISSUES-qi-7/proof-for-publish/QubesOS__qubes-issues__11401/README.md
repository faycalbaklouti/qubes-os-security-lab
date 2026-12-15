# qubes-issues#11401: backup verification spends minutes on a crafted scrypt header

Issue: https://github.com/QubesOS/qubes-issues/issues/11401. Fix: https://github.com/QubesOS/qubes-core-admin-client/pull/545.

`qvm-backup-restore --verify-only` checks the backup header with `scrypt dec -f`. A header can ask for a large scrypt cost, and the verification then keeps a dom0 core busy until scrypt is done. Only then does it reject the header. This run shows it with the steps of the issue, run as written in dom0, and times the same steps for three values of `p`.

## What was run

Don't run this script on a shared system: its cleanup deletes every `/var/tmp/restore*` path that appeared during the run, whoever created it. It is kept as the record of what ran. Script: `restore-steps.sh`, started as `restore-steps.sh 14 10 12`. Output: `restore-steps.raw.log`, unedited. Its last line comes from the launcher. The script works in a scratch directory. For each value of `p` it builds a backup that holds only a header and a deliberately invalid HMAC file. The scrypt header of that file asks for `logN=14 r=8` and the given `p`. Then it times `qvm-backup-restore --verify-only` on that backup. After the first value it also runs scrypt without `-f` on the same file.

## Result

| `p` | Time of `qvm-backup-restore --verify-only` | Result |
|---|---|---|
| 2^10 | 21.4 s | "Corrupted backup header (hmac verification failed)", exit 1 |
| 2^12 | 1 min 24.9 s | the same |
| 2^14 | 5 min 34.6 s | the same |

On the 2^14 file, `scrypt dec` without `-f` stops at once with "Decrypting file would take too much CPU time" (rc=1).

## Environment

The machine ran Qubes OS 4.3.2 on bare metal with an Intel Xeon E-2386G. Dom0 reported 3875 MiB of RAM, and KSM was off, since the result is a time. The admin client was at 4.3.36 (`qubes-core-admin-client` and its Python library). `rpm -V python3-qubesadmin` reported no changes before or after the run. scrypt was at 1.3.3. Date: 14 Dec 2026. The script removed its scratch directory at the end.

Not covered: a full restore, and a backup read from a qube.

Models used: verification by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
