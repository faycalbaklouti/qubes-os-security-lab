# qubes-core-qubesdb#89, earlier version: QubesDB behaved the same as `main` in a live regression run

The earlier version of the PR zeroed memory before freeing it and fixed leaks on error paths. That has no user-visible effect by design, so the live run was a regression check. The PR build and a build of `main` gave the same result at every step. The raw output is in [`run.log`](run.log).

Pull request: [QubesOS/qubes-core-qubesdb#89](https://github.com/QubesOS/qubes-core-qubesdb/pull/89), open on 18 December 2026. This page covers an earlier head, `26bc7ef9`. The pull request now holds a different one-line change, head `2128bd8f` ("daemon: check the value allocation before copying into it"), which has its own record: [QubesOS__qubes-core-qubesdb__89-rev2](../QubesOS__qubes-core-qubesdb__89-rev2/README.md).

## Result

| Step | Base (`main`) | PR |
|---|---|---|
| qube start, `/name`, dom0 -> qube write | ok | ok |
| 40,000 writes of 3,000 bytes from root in the qube | dom0 copy 40,000 entries, RSS 2,124 -> 124,000 KiB | dom0 copy 40,000 entries, RSS 1,884 -> 123,760 KiB |
| the qube removes `/l3/` | both copies empty, dom0 RSS 32,716 KiB | both copies empty, dom0 RSS 32,476 KiB |
| watch, dom0 write after the flood | ok | ok |
| restart of `qubes-db` in the qube, then dom0 -> qube write | ok after reconnect | ok after reconnect |
| shutdown | 4 s | 3 s |

The qube removed its entries with `qubesdb-rm /l3/`, and restarted its QubesDB with `systemctl restart qubes-db`. The PR build ran inside the test qube and as that qube's dom0-side `qubesdb-daemon` (`95ad9d98...`, matching the binary in the PR RPM). The base build ran in a second qube. The setup, package swap and script are the same as for [QubesOS/qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88). The log also includes a third qube running the #88 build.

## What was tested

- PR head `26bc7ef9`, built as `qubes-db*-4.3.4-1.fc41.l3pr89` (dom0) and `-fc44.l3pr89` (qube).
- Base: a build of `main` `ec6e8299` (tag `v4.3.4`).
- How both were built: [`BUILD.md`](BUILD.md) and [`build-method/`](build-method/). The RPM checksums are in [`rpms.sha256`](rpms.sha256).

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes. Date: 2026-12-12.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0 during the runs), and Xen does not merge guest pages. So neither affects the memory figures above.

## Notes on the raw logs

The `reference ...` lines near the top of `run.log` show the SHA-256 of an empty file. The script extracted `./usr/sbin/qubesdb-daemon`, but the RPM stores it as `/usr/bin/qubesdb-daemon` (`/usr/sbin` is a symlink on Fedora). [`daemon-hashes.txt`](daemon-hashes.txt) has the correct hashes of the binaries inside the RPMs. They match the `/proc/<pid>/exe` hashes in `run.log` and [`swaplog.log`](swaplog.log).

## Not covered

- The error paths that the PR fixed (`malloc` failure in `qubesdb_write()`, a failing `init_vchan()` reconnect). They can't be triggered on a live system without fault injection. The PR's ASan/UBSan harness covers them.
- The Windows CI build. The runner could not start its build qube (see [`ci.txt`](ci.txt)).

## Files

- [`run.log`](run.log): the whole run, for the base build, the #88 build and the PR build.
- [`swaplog.log`](swaplog.log) and [`swap-start.sh`](swap-start.sh): the dom0 package swaps.
- [`tqdb.sh`](tqdb.sh) and [`flood.sh`](flood.sh): the test script in dom0 and the write flood in the qube.
- [`daemon-hashes.txt`](daemon-hashes.txt): the hashes of the daemon binaries in the RPMs.
- [`ci.txt`](ci.txt): the CI results on the PR head.
- [`traces.md`](traces.md), [`traces/`](traces/) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, the same traces as files, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
