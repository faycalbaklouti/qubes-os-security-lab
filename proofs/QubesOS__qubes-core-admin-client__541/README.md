# qubes-core-admin-client#541: after a qubesd restart, dom0 tools stopped asking for each power state with the PR's first version

In the 30 seconds after a qubesd restart, dom0 clients made 127 calls to read a qube's power state with the main branch, and none with the first version of the pull request. The call is `admin.vm.CurrentState`, and other tests on the shared machine may have made part of the 127. With the PR, the tools took the power states from the list of qubes they fetch anyway. Qube states stayed correct, and both tools kept running. The runs were on Qubes OS 4.3.2 on physical hardware, and the log is [`raw/run-c541.log`](raw/run-c541.log).

This page tested the head `873d64a6ba3499640297913fd9977a3a45a88e28` of [QubesOS/qubes-core-admin-client#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541), on `main`. The pull request was revised later: it now also keeps a power state that is already in the cache. The [record of the revision](../QubesOS__qubes-core-admin-client__541-r4/README.md) tests it.

## What was run

Each run restarted the real dom0 tools on the new library, both as the desktop user: `qui-domains` through its widget wrapper, and `qvm-start-daemon --all --watch`. Then qubesd was restarted, which is the `connection-established` case the PR is about. The script counted every Admin API call that dom0 clients made in the next 30 s, from qubesd's own log (`--log-dom0-call`).

## Result

The window is the 30 s after `systemctl restart qubesd`.

| Build | `CurrentState` calls | all dom0 calls |
|---|---|---|
| main `9bd168a` | 127 | 883 |
| PR head `873d64a6` | 0 | 153 |

The `CurrentState` column counts the `admin.vm.CurrentState` calls of all dom0 clients.

The regression check was the same in both arms. While qui-domains and qvm-start-daemon ran, `qvm-ls` showed the right states, and a qube was started and stopped. Both tools were still running afterwards.

Other tests on the shared machine also started and created qubes during the before window: `admin.vm.Start` x11 and `admin.vm.Create.*` x3 appear there. So the 883 total is not a clean comparison, and part of the 127 `CurrentState` calls may come from their tools. In the after window, no dom0 client called `admin.vm.CurrentState`, qui-domains and qvm-start-daemon included.

Both arms log `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'` in the user journal, from a 4.3 widget. The before arm also logs an `AttributeError` in qui-devices, a 4.3 widget running against the 4.4 library. Neither is related to this PR.

## Environment

- Tested on 2026-12-12, 11:57-11:59 UTC. The full `main` stack ran on bare metal.
- Both arms ran qubes-core-dom0 from `main` at `d6f47cb4`.
- The client was `main` at `9bd168a`, the merge base, before, and the PR head after.
- Everything was built as RPMs and installed on a Qubes OS 4.3.2 dom0 with Xen 4.19.6.
- KSM was off in dom0. The test counts calls in fixed windows and measures no memory.

The PR description says that the change does not apply to 4.3, which has a different `VMCollection`. So the 4.3 client was not tested.

## Not covered

The PR's counts for qui-domains and for qvm-start-daemon on their own were not measured, because qubesd logs no client PID. Qube Manager was not run.

## Files

- [`raw/run-c541.log`](raw/run-c541.log): the run on this page.
- [`traces.md`](traces.md): the traces written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
