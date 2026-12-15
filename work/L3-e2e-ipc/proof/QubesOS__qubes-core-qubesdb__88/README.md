# QubesOS/qubes-core-qubesdb#88: per-VM dom0 quotas and non-blocking Xen vchan

PR head tested: `d6b5e283`, built as `qubes-db*-4.3.4-1.fc41.l3pr88` (dom0) and `-fc44.l3pr88` (qube). Before: a build of `main` `ec6e8299` (tag `v4.3.4`, the PR's base), `qubes-db*-4.3.4-1.{fc41,fc44}.l3base`. See `BUILD.md`.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, Fedora 44 qubes. dom0 normally runs the official `qubes-db-4.3.3-1.fc41`. Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages). This matters here because the result is a dom0 RSS figure.

## Setup

- `e2e-l3-q0`: base build inside the qube and as its dom0-side `qubesdb-daemon` (`5b91686c...`).
- `e2e-l3-q88`: PR build on both sides (dom0 daemon `b36ff99b...`).
- The dom0 package was installed for a few seconds under the host lock while each qube started, then the official 4.3.3 RPMs were reinstalled (`rpm -V` clean; `swaplog-*.log`). The hashes of `/proc/<pid>/exe` match the `qubesdb-daemon` binaries inside the base and PR RPMs. dom0's own `qubesdb-daemon` was not touched.

Script `tqdb.sh`, raw output `run.log` (it also covers #89).

## What was run

As root in each qube, `qubesdb-write` stored 40,000 entries of 3,000 bytes (about 117 MiB) under `/l3/`. The qube's daemon forwards each write to the qube's daemon in dom0. dom0 then counted the entries in its copy (`qubesdb-list -d <qube> /l3/`) and read the dom0 daemon's RSS.


The `reference ...` lines near the top of `run.log` show the SHA-256 of an empty file: the script extracted `./usr/sbin/qubesdb-daemon`, but the RPM stores it as `/usr/bin/qubesdb-daemon` (`/usr/sbin` is a symlink on Fedora). `daemon-hashes.txt` has the correct hashes of the binaries inside the RPMs; they match the `/proc/<pid>/exe` hashes in `run.log` and `swaplog.log`.

## Result

| | Base (`main` ec6e8299) | PR |
|---|---|---|
| dom0 `qubesdb-daemon` RSS for the qube, before -> after the flood | 2,124 -> 124,000 KiB | 2,000 -> 19,040 KiB |
| entries under `/l3/` in dom0's copy | 40,000 | 5,592 (the 16 MiB value quota) |
| dom0 daemon log | nothing | `VM quota exceeded, refusing writes that need more room` |

Regression, same for base and PR: before the flood the qube started and read `/name` and a value written by dom0; after the flood a dom0 write (not counted in the quota) still reached the qube; `qubesdb-rm /l3/` emptied both copies; a watch fired; `systemctl restart qubes-db` in the qube reconnected and kept both values; the qube shut down normally (4 s).

Note: inside the qube `qubesdb-write` still reports success and the qube's own copy keeps all 40,000 entries; only dom0's copy is capped. The queued-reply quota (a qube that never reads replies) was not exercised: that needs a custom vchan client in the qube.
