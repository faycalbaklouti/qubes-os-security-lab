# QubesOS/qubes-core-agent-windows#19: end-to-end test in a real Windows qube

PR head tested: `4a00bf6d4b47e8a28547be688969aabf5f7bab5d` (base `02d51a15`, main), together with QubesOS/qubes-windows-utils#11 head `69793a08ec158e7c373b49ba8b100b642ecc6b97`, which it requires (`QpsGetClientToken()`).

## Environment
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`. No KSM in dom0. dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Windows qube `e2e-l7-win`: Windows 11 Enterprise Evaluation 10.0.26300.9457, created with qvm-create-windows-qube, stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` (r4.3 current-testing, built from the PR bases core-agent-windows `02d51a1` and windows-utils `4bc6beb`). Admin account `user` is logged on; a second local account `e2euser` is a standard user (not logged on).
- Calling qube `e2e-l7-mgmt` (Fedora 44). Test service `e2e.L7Echo` in `e2e-l7-mgmt`; policy `e2e.L7Echo * e2e-l7-win e2e-l7-mgmt allow`.
- PR build: `qrexec-agent.exe` (this PR) and `windows-utils.dll` (windows-utils#11) built with the EWDK through qubes-builderv2's local Windows build script (same build as the #20 record: `build-all.ps1`, `variants.txt` there). Installed over the stock files by a SYSTEM scheduled task (`l7b-swap.ps1`, `doswap.ps1`; the in-use `windows-utils.dll` is renamed first, then replaced), qube rebooted, hashes logged before and after; stock restored the same way afterwards.

| file | stock QWT 4.3.0-1 | PR build |
|---|---|---|
| `qrexec-agent.exe` | `bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93` | `c315f177e666bd0b8b4bf5119360cc6988561deafe7da240265b52062323c675` |
| `windows-utils.dll` | `e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20` | `db6b9fd7b20cb142e69e2f866226963a46e3537917be3b4529ce528330e4642c` |

## Test
`l7b-pr19.ps1` runs inside the Windows qube as the admin user. It starts the stock `qrexec-client-vm.exe` as the standard user `e2euser` (`Start-Process -Credential`), asking qrexec-agent to run the local handler `cmd.exe /c whoami > <marker>` of an `e2e.L7Echo` call under a chosen account. The marker file shows which account really ran the handler. Two normal-use calls are checked too: the logged-on admin asking for its own account, and a SYSTEM client (scheduled task) asking for the default `(null)` account.

| local handler requested by | stock QWT 4.3.0 | this PR |
|---|---|---|
| standard user `e2euser`, account `(null)` | **runs as `nt authority\system`** | mapped to the caller's account `e2euser` (agent log: `SetRequestUser: client 'e2euser' requested user '(null)', using the client's account`); handler not started, `e2euser` has no session |
| standard user `e2euser`, account `user` (the admin) | **runs as `host\user`** | mapped to `e2euser` (same log line); handler not started |
| standard user `e2euser`, account `E2EUSER` (own name, other case) | handler not started (`e2euser` has no session) | canonicalized to `e2euser`, handler not started (no session) |
| logged-on admin `user`, account `user` (regression) | runs as `host\user` | runs as `host\user` |
| SYSTEM client, account `(null)` (regression) | runs as `nt authority\system` | runs as `nt authority\system` |

`e2euser` is not logged on, so a handler that is correctly mapped to `e2euser` cannot start; the point is that it no longer runs as SYSTEM or as another user.

Regression after the swap (`l7b-reg.sh`, `runs/reg-pr19/`): qubes.VMShell (`qvm-run --pass-io`), qubes.Filecopy into the qube, the dom0 `qubes.NotifyTools` call at boot (agent log), and a seamless GUI app (Notepad via `qvm-run`, full-screen capture `runs/reg-pr19/screen.png`) all work.

## Logs
- `runs/pr19-before-stock-c.txt`: stock, full script (also `runs/pr19-before.txt`, an earlier stock run without the SYSTEM-client check).
- `runs/pr19-after-pr19.txt`: this PR + windows-utils#11.
- `runs/l7b-seq-pr19.txt`: the swap with file hashes and service state.
- `runs/reg-pr19/`: regression log and screenshot.

## Not covered
- A standard user who is logged on in their own session calling a service for themselves (the test account has no session).
- Windows 10 and Server; a full QWT installer built from this branch (only the two binaries were replaced).
- Back-to-back calls are occasionally flaky on stock too: in one stock-agent run (`runs/pr19-pr11-dll-only-stock-agent-b.txt`) and the first stock run the admin's own call did not start its handler; rerunning gave the expected result. Not related to this change.
