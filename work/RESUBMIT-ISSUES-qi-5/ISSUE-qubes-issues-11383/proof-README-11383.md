# Steps of qubes-issues#11383, run on 14 Dec 2026

The steps of [QubesOS/qubes-issues#11383](https://github.com/QubesOS/qubes-issues/issues/11383) as written, in dom0 of a Qubes OS 4.3.2 test install that runs in a VM, with `qubes-core-admin-client` 4.3.36-1 and `qubes-core-dom0` 4.3.53-1.

| backup | `qvm-backup-restore --verify-only` |
|---|---|
| complete | `-> Done.`, exit 0 |
| private volume removed, firewall file kept | `-> Done.`, exit 0 |
| private volume removed, no other file of the qube | `Not found in archive`, exit 1 |

The two throwaway qubes were removed at the end. `run.log` has the full output. Only the host lines and the list of qubes not selected for backup are left out. KSM was on in the host of the VM, and the results don't depend on timing or memory.

Models used: verification by Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
