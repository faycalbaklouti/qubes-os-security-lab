# QubesOS/qubes-core-admin#1007: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1007 ("perf(tarwriter): check a whole zero buffer at once"), head
`5ba01b24ab92f134361ab7dab3862e8048f7c83d`, base `main`. Tested 2026-12-12 13:36-13:39 UTC.

Evidence tier: live, bare metal. The whole `main` qubes-core-dom0 package was installed on a Qubes OS 4.3.2 dom0:
before = `main` `e27c86b6` (the PR's merge base), after = PR head, both built as RPMs (`qubes.xml` round trip
`main` -> 4.3.53 checked offline first). KSM: off in dom0 (timing numbers below are from a shared machine).

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run (dom0)

1. The backup's tar writer on two volumes that do not change between the runs (the qube `e2e-l1-a` stays halted;
   a saved revision of a fedora-44-xfce clone's 20 GiB root): `python3 -m qubes.tarwriter --override-name x/img
   <volume> - | tarhash.py`, twice per run. The member name in the tar header contains the writer's PID
   (`GNUSparseFile.<pid>`), so `tarhash.py` hashes everything after the file's own header: the GNU sparse map, the
   data and the end blocks.
2. `qvm-backup` of `e2e-l1-a` (default compression, encrypted), `qvm-backup-restore --verify-only`, a full restore
   with `--rename-conflicting`, then the restored private volume is compared byte for byte with the original
   (`e2e-l1-a` private: 150 MiB random, 400 MiB of written zeros, 200 x (4 KiB random + 1 MiB zeros)).

| | main `e27c86b6` | PR head `5ba01b24` |
|---|---|---|
| tar stream after the header, 2 GiB private volume | `681bba3e...4221d1`, 220,632,576 bytes | identical |
| tar stream after the header, 20 GiB template root (6.1 GB data) | `7474043c...81ed55b4`, 6,086,436,864 bytes | identical |
| tarwriter CPU (user), private volume, 2 runs | 0.67 s, 0.67 s | 0.26 s, 0.28 s |
| tarwriter CPU (user) / wall, template root, 2 runs | 6.02 / 16.2 s, 6.05 / 16.3 s | 2.93 / 13.1 s, 2.87 / 13.2 s |
| `qvm-backup` + `--verify-only` + restore | rc 0, 0, 0; restored private volume identical to the original | same |

Restore: signed `qubes-core-dom0-4.3.53-1.fc41` reinstalled, `rpm -V` clean apart from the pre-existing
`/var/run/qubes` note, restored test qubes removed.

## Not covered

Timings come from single pairs of runs on a shared machine; they show the direction, not a benchmark. An earlier
attempt (`raw/run-1007-try2.log`) compared a qube that was started between the runs and a template root that failed
to read; it is kept for completeness, and this run replaces it.

Files: `raw/run-1007.log`, `raw/tarhash.py`, `traces.md`.
