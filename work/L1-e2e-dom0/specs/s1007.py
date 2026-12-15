from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
readme = f"""# QubesOS/qubes-core-admin#1007: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1007 ("perf(tarwriter): check a whole zero buffer at once"), head
`5ba01b24ab92f134361ab7dab3862e8048f7c83d`, base `main`. Tested 2026-12-12 13:36-13:39 UTC.

Evidence tier: live, bare metal. The whole `main` qubes-core-dom0 package was installed on a Qubes OS 4.3.2 dom0:
before = `main` `e27c86b6` (the PR's merge base), after = PR head, both built as RPMs (`qubes.xml` round trip
`main` -> 4.3.53 checked offline first). KSM: off in dom0 (timing numbers below are from a shared machine).

Environment: {ENV}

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
"""
tested = """Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6) with the whole `main` qubes-core-dom0 built as an RPM: `e27c86b6` (merge base) before, this PR's head `5ba01b24` after. The tar writer produced the same stream after the PID-named header (sparse map and data, sha256) for a 2 GiB qube private volume and a 20 GiB template root (6.1 GB of data), and its CPU time went from 0.67 to 0.27 s and from 6.0 to 2.9 s (wall 16.2 to 13.1 s, one shared machine). `qvm-backup`, `--verify-only` and a full restore worked in both runs, and the restored private volume is byte-identical to the original. Raw log and traces: <PROOF_URL>"""
write("s1007", dict(dir="QubesOS__qubes-core-admin__1007", logs=[RAW + "logs/run-1007.log"], readme=readme, tested=tested,
      build=core_build("main e27c86b604addabc59b89ebac42cfe50f3fe2908 (PR merge base)", "qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm",
                       "8623ed01b110203539b56da20956fabe7846731a2933a2593d9c71294c7c23b3",
                       "PR head 5ba01b24ab92f134361ab7dab3862e8048f7c83d", "qubes-core-dom0-4.4.1-1.l1pr1007.fc41.noarch.rpm",
                       "c1045dcf0bb47c17bd8e9b1bcb84a6a89278afa049ee1b711304e1e154d9e022",
                       "# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves)."),
      files=[[RAW + "tarhash.py", "raw/tarhash.py"], [RAW + "logs/run-1007-try2.log", "raw/run-1007-try2.log"]]))
