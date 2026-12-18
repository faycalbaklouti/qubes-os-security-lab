# qubes-core-qrexec#259, earlier head `5bd47686`: an idle qrexec agent no longer wakes up every second

On bare-metal Qubes OS 4.3.2, the qrexec agent of an idle qube woke up about once a second with the stock package. With head `5bd47686` of [the pull request](https://github.com/QubesOS/qubes-core-qrexec/pull/259), the main thread of the agent recorded no context switches in three idle minutes. Normal calls, agent restarts and shutdown behaved the same as stock.

[QubesOS/qubes-core-qrexec#259](https://github.com/QubesOS/qubes-core-qrexec/pull/259) is open on 18 December 2026. It was revised on 16 December 2026 to head `abf969b7`, with a reworked fix and its tests in separate commits. The [record of that revision](../QubesOS__qubes-core-qrexec__259-v3/README.md), which the PR description links, has its own run on bare-metal Qubes OS 4.3.2 from 16 December 2026.

## Result

| Check | Stock 4.3.15 | PR |
|---|---|---|
| Agent main-thread context switches per 60 s idle (3 windows) | **60, 59, 62** | 0, 0, 0 |
| 200 `qvm-run` calls (regression) | 0 failures, 74.4 s | 0 failures, 77.8 s |
| `systemctl restart` (SIGTERM) x3 (regression) | 47, 70, 20 ms, agent answers after | 65, 36, 20 ms, agent answers after |
| Shutdown (regression) | 2.9 s | 3.2 s |

Raw logs: [`run.log`](run.log). [`traces.md`](traces.md) groups the same traces by run in folded blocks.

## What was run

Two app qubes were started side by side: one with the stock `qubes-core-qrexec-vm-4.3.15-1.fc44` and one with the PR build. In the logs their names end in `-astock` and `-a259`. The test script is [`t259.sh`](t259.sh).

1. Idle wake-ups: a detached sampler inside each qube read the voluntary + involuntary context switches of the main thread of the agent from `/proc/<PID>/task/<PID>/status` at 0, 60, 120 and 180 s. No qrexec call ran during the windows.
2. 200 sequential `qvm-run --pass-io <QUBE> true` calls from dom0 per qube.
3. SIGTERM: `systemctl restart qubes-qrexec-agent` three times in each qube, then a call through the restarted agent.
4. `qvm-shutdown --wait` time.

## Versions and builds

- PR head: `5bd47686`.
- Tested code: the PR commit applied to `v4.3.15`. The build used commit `d6a14cd3`, with the same `+`/`-` lines as the PR. It was built as `qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr259` ([`BUILD.md`](BUILD.md)).
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 and qube kernel 6.18.64-1.qubes.fc41, template `fedora-44-xfce`. dom0 has the stock `qubes-core-qrexec-dom0-4.3.15-1.fc41`, unchanged. Date: 2026-12-12.
- KSM was off: dom0 `/sys/kernel/mm/ksm/run` was 0 during the runs, and Xen does not merge guest pages. That matters because the table reports timing figures.

## Not covered

The trigger-request expiry path (`TRIGGER_CLIENT_TIMEOUT`) was not exercised live. Only the unit tests in the PR cover it.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
