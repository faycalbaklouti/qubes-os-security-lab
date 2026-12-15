# qubes-issues#11401: how the scrypt work of a forged backup header grows with p

Issue: https://github.com/QubesOS/qubes-issues/issues/11401. Fix: https://github.com/QubesOS/qubes-core-admin-client/pull/545.

The steps of the issue build a 207-byte header that declares `logN=14 r=8 p=2^24`. They show that `scrypt dec -f`, which is how `qvm-backup-restore` calls scrypt, is still running on it after 30 seconds. This record times smaller values of `p`, where the call ends, to estimate how long the header of the steps would take.

## What was run

The script `time-p.sh` builds the same header with `p` from 2^4 to 2^8. It times the scrypt call of the restore on each. Output: `time-p.log`. The log is unedited except for the host name in its first line.

The machine was a virtual machine with an AMD EPYC-Genoa processor and scrypt 1.3.2, not a Qubes system: the call needs none. Each run used one core.

## Result

| `p` | Time until `scrypt: Passphrase is incorrect` |
|---|---|
| 2^4 | 0.75 s |
| 2^5 | 1.47 s |
| 2^6 | 2.93 s |
| 2^7 | 5.98 s |
| 2^8 | 12.01 s |

Each doubling of `p` doubles the time. At that rate `p=2^24` takes 2^16 times 12 s, which is about nine days on this machine.

That figure is an extrapolation. No run with `p=2^24` was left to finish, and nothing here was measured in dom0. The bare-metal record of the fix shows the real restore stuck at this step for a header with `p=2^14`: [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/62208869ab45a66dab3aa808c10ffb7f7e4495b7/proofs/QubesOS__qubes-core-admin-client__545/README.md).

Models used: verification by Claude Fable 5.2, text by Claude Fable 5.2.
