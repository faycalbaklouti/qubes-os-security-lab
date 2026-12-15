# QubesOS/qubes-windows-utils#11: end-to-end test in a real Windows qube

PR head tested: `69793a08ec158e7c373b49ba8b100b642ecc6b97` (base `4bc6bebc`, main).

This PR adds `QpsGetClientToken()` and changes no existing caller. Two things were checked on a live system: existing Qubes Windows Tools binaries keep working with the new `windows-utils.dll`, and the new API does what QubesOS/qubes-core-agent-windows#19 needs from it.

## Environment
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`. No KSM in dom0. dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457 with stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` (built from windows-utils `4bc6beb`, this PR's base). Admin `user` logged on; standard user `e2euser` not logged on.
- `windows-utils.dll` built from this branch with the EWDK through qubes-builderv2's local Windows build script, installed in `C:\Windows\System32` by a SYSTEM task (the loaded DLL is renamed, the new one copied, qube rebooted), hashes logged; stock restored afterwards.

| `windows-utils.dll` | sha256 |
|---|---|
| stock QWT 4.3.0-1 | `e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20` |
| this PR | `8e2f9deaec91ac34027ee838da6aaa0cb2cede9f6b8470de2d9dd35bfc66a728` |

## Results
| check | stock DLL | this PR's DLL |
|---|---|---|
| stock `qrexec-agent.exe`, `qrexec-client-vm.exe`, `gui-agent.exe`, qubesdb and services start and work (qubes.VMShell, qubes.Filecopy, dom0 `qubes.NotifyTools`, seamless Notepad) | yes | yes (`runs/reg-pr11-dll/`) |
| stock agent, handler accounts requested by the standard user `e2euser` for `(null)` / `user` | `nt authority\system` / `host\user` | same (`runs/pr19-pr11-dll-only-stock-agent.txt`): no behaviour change without a caller of the new API |
| with qrexec-agent from core-agent-windows#19, which calls `QpsGetClientToken()` | n/a | the agent gets the client token and maps both requests to `e2euser` (`SetRequestUser: client 'e2euser' requested user '(null)', using the client's account`), SYSTEM clients and the admin's own calls unchanged (`runs/pr19-after-pr19.txt`) |

The full core-agent-windows#19 record (same run) has the before/after table for the qrexec-agent side.

## Not covered
- Short-lived pipe clients racing the token capture under load (only one client at a time was tested).
- Windows 10 and Server; a full QWT installer built from this branch.
- In one stock-agent run (`runs/pr19-pr11-dll-only-stock-agent-b.txt`) the admin's own call did not start its handler; the same flake was seen with the stock DLL earlier and a rerun passed. Not related to this change.
