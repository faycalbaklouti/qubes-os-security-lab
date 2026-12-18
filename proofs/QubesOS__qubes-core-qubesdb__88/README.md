# qubes-core-qubesdb#88, earlier head `d6b5e283`: dom0 limits its copy of each qube's QubesDB data

A qube can make the dom0 QubesDB daemon that serves it grow by writing many entries. In the test on bare-metal Qubes OS 4.3.2, 40,000 entries of 3,000 bytes took that daemon from 2,124 to 124,000 KiB of memory. With head `d6b5e283` of [the pull request](https://github.com/QubesOS/qubes-core-qubesdb/pull/88), dom0 stopped accepting the qube's entries at a 16 MiB quota, and the daemon ended at 19,040 KiB.

[QubesOS/qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) is open on 18 December 2026. It was revised on 16 December 2026 to head `f1716f16`, with a reworked change. The [record of that revision](../QubesOS__qubes-core-qubesdb__88-rev2/README.md), which the PR description links, has its own run on bare-metal Qubes OS 4.3.2 from 16 December 2026.

## Result

| | Base (`main` ec6e8299) | PR |
|---|---|---|
| dom0 `qubesdb-daemon` RSS for the qube, before -> after the flood | 2,124 -> **124,000 KiB** | 2,000 -> 19,040 KiB |
| entries under `/l3/` in dom0's copy | 40,000 | 5,592 (the 16 MiB value quota) |
| dom0 daemon log | nothing | `VM quota exceeded, refusing writes that need more room` |

Regression, same for base and PR:

- Before the flood the qube started and read `/name` and a value written by dom0.
- After the flood a dom0 write (not counted in the quota) still reached the qube.
- `qubesdb-rm /l3/` emptied both copies.
- A watch fired.
- `systemctl restart qubes-db` in the qube reconnected and kept both values.
- The qube shut down normally (4 s).

Inside the qube `qubesdb-write` still reports success, and the qube's own copy keeps all 40,000 entries. Only dom0's copy is capped.

Raw logs: [`run.log`](run.log) contains the test script's output and also covers [QubesOS/qubes-core-qubesdb#89](https://github.com/QubesOS/qubes-core-qubesdb/pull/89). [`traces.md`](traces.md) holds the same traces as folded blocks.

## What was run

As root in each qube, `qubesdb-write` stored 40,000 entries of 3,000 bytes each under `/l3/`, 114.4 MiB of values. The test script labels this flood "about 117 MiB". The qube's daemon forwards each write to its counterpart in dom0. dom0 then counted the entries in its copy (`qubesdb-list -d <QUBE> /l3/`) and read the RSS of that dom0 daemon. The test script is [`tqdb.sh`](tqdb.sh).

Two qubes were used:

- One has the base build inside the qube and as its dom0-side `qubesdb-daemon` (`5b91686c...`). In the logs its name ends in `-q0`.
- The other has the PR build on both sides (dom0 daemon `b36ff99b...`). In the logs its name ends in `-q88`.

The dom0 package was installed for a few seconds while each qube started. Then the official 4.3.3 RPMs were reinstalled, with `rpm -V` clean ([`swaplog.log`](swaplog.log)). dom0's own `qubesdb-daemon` was not touched.

## Hashes in the log

The `reference ...` lines near the top of `run.log` show the SHA-256 of an empty file. The script extracted `./usr/sbin/qubesdb-daemon`, but the RPM stores the file as `/usr/bin/qubesdb-daemon` (`/usr/sbin` is a symlink on Fedora). [`daemon-hashes.txt`](daemon-hashes.txt) has the correct hashes of the binaries inside the RPMs. They match the `/proc/<PID>/exe` hashes in `run.log` and `swaplog.log`.

## Versions and builds

- PR head tested: `d6b5e283`, built as `qubes-db*-4.3.4-1.fc41.l3pr88` for dom0 and `-fc44.l3pr88` for the qube.
- Before: a build of `main` `ec6e8299` (tag `v4.3.4`, the base of the PR), `qubes-db*-4.3.4-1.{fc41,fc44}.l3base`. The builds are described in [`BUILD.md`](BUILD.md).
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, Fedora 44 qubes. dom0 normally runs the official `qubes-db-4.3.3-1.fc41`. Date: 2026-12-12.
- KSM was off: dom0 `/sys/kernel/mm/ksm/run` was 0 during the runs, and Xen does not merge guest pages. This matters here because the result is a dom0 RSS figure.

## Not covered

The queued-reply quota, for a qube that never reads replies, was not exercised. That needs a custom vchan client in the qube.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
