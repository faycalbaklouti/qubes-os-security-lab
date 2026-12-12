# QubesOS/qubes-core-qubesdb#89: zero freed structs and buffers, clean up init_vchan

PR head tested: `26bc7ef9`, built as `qubes-db*-4.3.4-1.fc41.l3pr89` (dom0) and `-fc44.l3pr89` (qube). Base: a build of `main` `ec6e8299` (tag `v4.3.4`). See `BUILD.md`.

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes. Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

This PR has no user-visible effect by design (it zeroes memory before it is freed and fixes leaks on error paths), so the live run is a regression check: the PR build runs both inside the qube `e2e-l3-q89` and as its dom0-side `qubesdb-daemon` (`95ad9d98...`, matching the binary in the PR RPM), through the same workload as the base build in `e2e-l3-q0`. Setup, package swap and script are the same as for #88 (`tqdb.sh`, `run.log`).


The `reference ...` lines near the top of `run.log` show the SHA-256 of an empty file: the script extracted `./usr/sbin/qubesdb-daemon`, but the RPM stores it as `/usr/bin/qubesdb-daemon` (`/usr/sbin` is a symlink on Fedora). `daemon-hashes.txt` has the correct hashes of the binaries inside the RPMs; they match the `/proc/<pid>/exe` hashes in `run.log` and `swaplog.log`.

## Result

| Step | Base (`main`) | PR |
|---|---|---|
| qube start, `/name`, dom0 -> qube write | ok | ok |
| 40,000 writes of 3,000 bytes from root in the qube | dom0 copy 40,000 entries, RSS 2,124 -> 124,000 KiB | dom0 copy 40,000 entries, RSS 1,884 -> 123,760 KiB |
| `qubesdb-rm /l3/` in the qube | both copies empty, dom0 RSS 32,716 KiB | both copies empty, dom0 RSS 32,476 KiB |
| watch, dom0 write after the flood | ok | ok |
| `systemctl restart qubes-db` in the qube, then dom0 -> qube write | reconnects, ok | reconnects, ok |
| shutdown | 4 s | 3 s |

Not covered: the error paths that the PR fixes (`malloc` failure in `qubesdb_write()`, a failing `init_vchan()` reconnect) cannot be triggered on a live system without fault injection; they are covered by the PR's ASan/UBSan harness. The Windows build in CI did not run (the CI runner could not start its build qube; see `ci.txt`).
