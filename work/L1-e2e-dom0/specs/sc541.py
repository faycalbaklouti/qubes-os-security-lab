from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
build = """# The PR targets main (python3-qubesadmin 4.4.3), which needs qubes-core-dom0 >= 4.4.1. All packages were built
# from git the way they ship (rpmbuild of the repo specs in a Fedora 41 container):
dom0 (both arms): qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm (main d6f47cb4)  sha256 5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e
before: main 9bd168a0688eb48ff711a45994b393adcb1d9945 (PR merge base)
  python3-qubesadmin-4.4.3-1.l1main541base.fc41.noarch.rpm       sha256 c57795f477eb3cfcb30168de9d27b4f7dbd6db4714cb92c43abfac55ef2f09c0
  qubes-core-admin-client-4.4.3-1.l1main541base.fc41.noarch.rpm  sha256 791729ac92c9c8d275cd423dd0909df80990e835af14c38c66ca09fcddc8b0ec
after:  PR head 873d64a6ba3499640297913fd9977a3a45a88e28
  python3-qubesadmin-4.4.3-1.l1pr541.fc41.noarch.rpm             sha256 2be3ed63ea2c62c0bad934119afb6a81af324d83ef3933aa68ab5e4e8c781665
  qubes-core-admin-client-4.4.3-1.l1pr541.fc41.noarch.rpm        sha256 4d863fb3578a23f72555fe90bacf6980dd3fb4d5b713765d1a1344c1d40a6de6
# client packages installed with rpm -Uvh --oldpackage --nodeps (main's qubes-core-admin-client asks for
# qubes-core-qrexec >= 4.4.2; dom0 has 4.3.15, which the tools used here do not need)
# qubesd ran with a runtime drop-in: Environment=QUBES_LOG_DOM0_CALL=1, ExecStart=/usr/bin/qubesd --verbose
# restore: signed qubes-core-dom0-4.3.53, python3-qubesadmin/qubes-core-admin-client 4.3.36; drop-in removed
"""
readme = f"""# QubesOS/qubes-core-admin-client#541: end-to-end test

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
"""
tested = """Tested on a bare-metal Qubes OS 4.3.2 machine with the whole `main` stack built as RPMs (qubes-core-dom0 `d6f47cb4`, client `9bd168a` before, this PR's head `873d64a6` after). After restarting qui-domains and `qvm-start-daemon --all --watch` on each library, qubesd was restarted and dom0's Admin API calls were counted from qubesd's `--log-dom0-call` log for 30 s: 127 `admin.vm.CurrentState` calls before (the machine is shared, so some may come from other test tools), none at all with this PR. `qvm-ls` states were right and both tools kept running while a qube started and stopped. Raw log and traces: <PROOF_URL>"""
write("sc541", dict(dir="QubesOS__qubes-core-admin-client__541", logs=[RAW + "logs/run-c541.log"], readme=readme, tested=tested, build=build))
