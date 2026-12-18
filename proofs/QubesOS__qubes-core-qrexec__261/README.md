# qubes-core-qrexec#261, closed: a service argument over 4 KiB and the qrexec daemon (first version of the change)

A qube can make its own qrexec daemon in dom0 exit: it calls a service whose name plus argument exceeds about 4 KiB in length. After that, dom0 cannot reach the qube over qrexec until the qube is restarted. This was shown on bare-metal Qubes OS 4.3.2. With head `2e2737bf` of the pull request, in qubes whose agent and daemon both had the change, the call was delivered and both daemons stayed up. This run did not cover a target qube that still has the official agent.

[QubesOS/qubes-core-qrexec#261](https://github.com/QubesOS/qubes-core-qrexec/pull/261) was closed without merging on 16 December 2026, with [a comment](https://github.com/QubesOS/qubes-core-qrexec/pull/261#issuecomment-7769015955) that gives the reason. The [record of 16 December](../QubesOS__qubes-core-qrexec__261-v3/README.md) tested a reworked version of the change. When dom0 had the change and the target still had the official agent, the target lost qrexec instead of the caller. That record says the head tested here probably behaves the same, but this head wasn't run that way.

## Result

Each column pairs the agent and the daemon of the same build.

| Check | Stock | PR |
|---|---|---|
| qube -> qube call with a 4,500-byte service argument | **`Request refused`**; the dom0 qrexec daemon of the caller exits, and dom0 cannot reach the qube over qrexec until the qube is restarted | delivered with the whole argument; both daemons stay up |
| dom0 -> qube `qvm-run` with a 5,013-byte command line | works (`5001` bytes counted) | works, also with the mixed qube |
| dom0 -> qube `qvm-run` with 8,013 / 20,013 / 60,013-byte command lines (stock only) | work | not run |

The call in the first row is `qrexec-client-vm <TARGET_QUBE> test.L3Count+<ARGUMENT>`, where `<ARGUMENT>` is the letter `a` repeated 4,500 times. With the PR the service saw `arglen=4500`. On stock, the last log line of the daemon is `Error while vchan recv params4(service_name), exiting`. A later call from dom0 then fails with `connect /var/run/qubes/qrexec.<QUBE_NAME>: No such file or directory`.

The three longer `qvm-run` command lines are in [`run-extra.log`](run-extra.log). `qvm-run` passes the command to `qubes.VMShell` on standard input. So in the two `qvm-run` rows the qrexec command line itself stayed short (see the correction below).

Regression: before the long calls, dom0 -> qube calls worked in all four calling qubes, and a short call from each of them to the stock target worked too. The four are the stock caller, the two PR qubes and the mixed qube, as listed under "Qubes in the test". After the long calls, dom0 calls still worked for the PR and mixed qubes.

Raw logs: [`run.log`](run.log) and [`run-extra.log`](run-extra.log). [`traces.md`](traces.md) holds the same traces as folded blocks.

## What the result means

On Xen the failure that a user can hit is the qube -> dom0 trigger message. A service call whose name plus argument is longer than about 4 KiB makes the `qrexec-daemon` of the calling qube exit.

Correction: this page used to say that long dom0 -> qube command lines already work on stock 4.3.15, up to the 60 KB tested. It concluded that the `MSG_EXEC_CMDLINE` part of the change is not needed for them on Xen. These runs don't show that, because `qvm-run` kept the qrexec command line short. In the [record of 16 December](../QubesOS__qubes-core-qrexec__261-v3/README.md), a 5013-byte command line sent with `qrexec-client -d` made the daemon of the target exit on the official packages, with `Error while vchan send buf, exiting`.

## Qubes in the test

| Qubes (end of the name in the logs) | Agent | Its dom0 `qrexec-daemon` |
|---|---|---|
| stock caller and target (`-x261s`, `-b`) | stock 4.3.15 | stock 4.3.15 (`a6f5ca99...`) |
| PR caller and target (`-x261p`, `-y261p`) | PR | PR (`4bb4965a...`, same hash as the binary in the PR RPM) |
| mixed qube (`-x261m`) | stock 4.3.15 | PR (mixed) |

The daemon hashes are read from `/proc/<PID>/exe` ([`swaplog-qrexec-261.log`](swaplog-qrexec-261.log), [`run.log`](run.log)). The PR package was installed in dom0 for 24 s, and then the stock RPMs were reinstalled with `rpm -V` clean.

The test script is [`t261.sh`](t261.sh). The target service `test.L3Count` prints the length of its argument and counts its input.

## Versions and builds

- PR head: `2e2737bf`.
- Tested code: the PR commit applied to `v4.3.15`. The build used commit `486b4e0b`, with the same `git patch-id` as the PR commit.
- Packages: `qubes-core-qrexec*-4.3.15-1.fc41.l3pr261` for dom0 and `-fc44.l3pr261` for the qubes. [`BUILD.md`](BUILD.md) describes the build and how the dom0 package was installed only while the test qubes started.
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, Fedora 44 qubes. Date: 2026-12-12.
- KSM was off: dom0 `/sys/kernel/mm/ksm/run` was 0 during the runs, and Xen does not merge guest pages. The test measures pass or fail, not a timing or memory figure.

## Not covered

- The libvchan-socket build. The PR says it deadlocks there.
- A PR caller that calls a stock target with a long argument. The record of 16 December covers this case for the reworked version.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
