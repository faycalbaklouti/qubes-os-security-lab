# qubes-issues#11383: the steps, run on 14 Dec 2026

Backup verification reports success on a backup that lacks the private volume of a qube, as long as another file of that qube is still in it. This folder holds one run of the steps of [QubesOS/qubes-issues#11383](https://github.com/QubesOS/qubes-issues/issues/11383) as written, in dom0 of a Qubes OS 4.3.2 test install.

## Result

| Backup | `qvm-backup-restore --verify-only` |
|---|---|
| complete | `-> Done.`, exit code 0 |
| private volume removed, firewall file kept | `-> Done.`, exit code 0 |
| private volume removed from a qube that has no other file | `tar: vm23: Not found in archive`, exit code 1 |

The `tar -tif` listings in the log show which files each copy holds.

## What ran

The five steps of the issue, then two controls: the complete backup, and a second qube without a firewall rule, whose whole directory goes with its private volume. The two throwaway qubes were removed at the end. `run.log` leaves out only the host lines and the list of qubes not selected for backup.

The file `tar-delete.txt` shows why step 3 uses a script. A Qubes backup is a series of concatenated tar streams, and on such a file GNU tar can't delete a member: it exits with an error and leaves the member in place.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only for tests. KSM is on in the host. Nothing here depends on memory or timing.
- dom0: `qubes-core-admin-client` 4.3.36-1.fc41, `qubes-core-dom0` 4.3.53-1.fc41.

## Not covered

- The fix, [QubesOS/qubes-core-admin-client#545](https://github.com/QubesOS/qubes-core-admin-client/pull/545), which has its own test record.

## Files

- `run.log`: the commands and their output.
- `tar-delete.txt`: the `tar --delete` check, run separately with GNU tar on a Linux host.

Written with AI assistance: AI models ran these steps on a Qubes OS 4.3.2 test install and wrote this page, and nobody checked it by hand.
