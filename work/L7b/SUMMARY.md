# L7b: Windows PR end-to-end tests (takes over L7), 12 Dec 2026

Environments: bare-metal perf2bm (Qubes OS 4.3.2, Xen 4.19.6, KSM off, dom0 boot_id 2b9452b8-...) for the QWT PRs and
qvm-create-windows-qube#102; aws4 (KVM, nested VT-x, KSM not used for timing claims) for Whonix-Installer#5.
QWT PR binaries: L7's EWDK builds (qubes-builderv2 local build script), swapped over stock QWT 4.3.0-1 by a SYSTEM task,
qube rebooted after each swap, hashes logged.

| PR | status | proof (tracker) | planned body |
|---|---|---|---|
| QubesOS/qubes-core-agent-windows#20 | proven (finished by L7 before hand-over) | 65c5360 | planned-body/QubesOS__qubes-core-agent-windows__20.md |
| QubesOS/qubes-core-agent-windows#19 | proven | 7a5375e | planned-body/QubesOS__qubes-core-agent-windows__19.md |
| QubesOS/qubes-windows-utils#11 | proven | f5c12f3 | planned-body/QubesOS__qubes-windows-utils__11.md |
| QubesOS/qubes-core-agent-windows#21 | proven (head c37142d already matches omeg's request; no rework needed) | 0d5031a | planned-body/qubes-core-agent-windows__21.md |
| QubesOS/qubes-gui-agent-windows#15 | proven | 579e315 | planned-body/QubesOS__qubes-gui-agent-windows__15.md |
| QubesOS/qubes-gui-agent-windows#16 | skipped: not tested, low value (steer) | - | - |
| QubesOS/qvm-create-windows-qube#102 | proven (local mirrors instead of GitHub: host has no uplink) | 88e9672 | planned-body/QubesOS__qvm-create-windows-qube__102.md |
| Whonix/Whonix-Installer#5 | proven; issue #4 headline claim refuted live | 9ba29f7 | planned-body/Whonix__Whonix-Installer__5.md |

Findings worth knowing:
- e2e-l7-win was down because L7's last swap installed the #19 qrexec-agent without its DLL (windows-utils.dll is
  loaded by other services and the copy failed). swap.ps1 now renames in-use files first and checks hashes.
- #21: the maintainer steer assumed an extension blocklist; the PR head has none since 10 Dec (CreateProcessW +
  FileEditor/Notepad). Tested that head; no push.
- Whonix-Installer: the recursive `where /r C:\` lookup never returns a planted file (Execute() logs its own
  "Execute: ..." line first). Real elevation paths: VBoxManage.exe in the installer's working directory, cmd.exe in
  its own directory. Issue Whonix/Whonix-Installer#4 should be corrected.
- Two harness bugs found and fixed: bash `wait` without a pid also waits for `>(tee)` (hung run-pr21/reg), and a
  background job of a non-interactive shell ignores SIGINT (fake Ctrl-C) -> sigdfl.py.

Cleanup: see status.json `cleanup` (all lane qubes, policy, QWT and scrot packages removed; libXcomposite kept because gtk3 needs it now).
