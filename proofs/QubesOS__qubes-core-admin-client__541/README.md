# QubesOS/qubes-core-admin-client#541: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/541 ("perf(app): fill empty power-state caches from
admin.vm.List"), head `873d64a6ba3499640297913fd9977a3a45a88e28`, base `main`. Tested 2026-12-12 11:57-11:59 UTC.

Evidence tier: live, bare metal, whole `main` stack: qubes-core-dom0 `main` `d6f47cb4` in both arms, client `main`
`9bd168a` (merge base) before and the PR head after, all built as RPMs and installed on a Qubes OS 4.3.2 dom0
(Xen 4.19.6). KSM: off in dom0. The PR body says the change does not apply to 4.3 (different `VMCollection`), so the
4.3 client was not tested.

## What was run

For each arm the real dom0 tools were restarted on the new library (`qui-domains` through its widget wrapper and
`qvm-start-daemon --all --watch` as the desktop user), then qubesd was restarted (this is the
`connection-established` case the PR is about) and every Admin API call made by dom0 clients in the next 30 s was
counted from qubesd's own log (`--log-dom0-call`).

| 30 s after `systemctl restart qubesd` | main `9bd168a` | PR head `873d64a6` |
|---|---|---|
| `admin.vm.CurrentState` calls (all dom0 clients) | 127 | 0 |
| all dom0 calls | 883 | 153 |
| regression: `qvm-ls` states; start and stop a qube while qui-domains and qvm-start-daemon run | correct, both still running | correct, both still running |

Caveat: the test machine is shared. In the before window other test lanes also started and created qubes
(`admin.vm.Start` x11, `admin.vm.Create.*` x3 appear in that window), so the 883 total is not a clean comparison and
part of the 127 `CurrentState` calls may come from their tools. In the after window no dom0 client made any
`admin.vm.CurrentState` call at all, including qui-domains and qvm-start-daemon after their reconnect.

Both arms log `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'` in the user journal from a 4.3
widget; the before arm also logs an `AttributeError` in qui-devices (4.3 widget against the 4.4 library). Neither is
related to this PR.

## Not covered

The PR's per-qube count for qui-domains and qvm-start-daemon separately was not measured (qubesd logs no client
PID). Qube Manager was not run.

Files: `raw/run-c541.log`, `traces.md`.
