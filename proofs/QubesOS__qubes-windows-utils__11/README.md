# qubes-windows-utils#11: the new client-token API, tested in a real Windows qube

The pull request adds a function that lets a pipe server identify its clients, and it changes no existing caller. The function is `QpsGetClientToken()`. On 12 December 2026, a live Windows 11 qube on bare-metal Qubes OS 4.3.2 ran with the new `windows-utils.dll`. The existing Qubes Windows Tools binaries kept working, and the new API gave the qrexec-agent of QubesOS/qubes-core-agent-windows#19 the client token it needs. The run logs are in [runs/](runs/).

The pull request is [QubesOS/qubes-windows-utils#11](https://github.com/QubesOS/qubes-windows-utils/pull/11), related to [QubesOS/qubes-issues#11362](https://github.com/QubesOS/qubes-issues/issues/11362). This record tested its head `69793a08ec158e7c373b49ba8b100b642ecc6b97`, on `main` at `4bc6bebc`. On 16 December the PR's commit was replaced by `e67fd496`, which changes only two comments and the commit message. So the compiled library is the same, as [the record of that revision](../QubesOS__qubes-windows-utils__11-rev/README.md) shows. On 18 December the PR was open, with no review.

## Results

With either DLL, the stock `qrexec-agent.exe`, `qrexec-client-vm.exe`, `gui-agent.exe`, qubesdb and the services start and work: `qubes.VMShell`, `qubes.Filecopy`, `qubes.NotifyTools` in dom0, and seamless Notepad ([runs/reg-pr11-dll/](runs/reg-pr11-dll/)).

With the stock agent, the standard user `e2euser` asked for the handler accounts `(null)` and `user`. With either DLL the handlers ran as `nt authority\system` and `host\user` ([runs/pr19-pr11-dll-only-stock-agent.txt](runs/pr19-pr11-dll-only-stock-agent.txt)).

With the qrexec-agent of QubesOS/qubes-core-agent-windows#19, which calls `QpsGetClientToken()`, the agent gets the client token and maps both requests to `e2euser`. SYSTEM clients and the calls of the administrator are unchanged ([runs/pr19-after-pr19.txt](runs/pr19-after-pr19.txt)). The log line for the standard user reads:

`SetRequestUser: client 'e2euser' requested user '(null)', using the client's account`

[The record of core-agent-windows#19](../QubesOS__qubes-core-agent-windows__19/README.md), from the same run, has the before and after table for the qrexec-agent side.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`. No KSM in dom0, and nothing here depends on timing or memory. dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457 with the stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1`, built from windows-utils `4bc6beb`, the base of this PR. The administrator `user` was logged on, and the standard user `e2euser` was not.
- `windows-utils.dll` was built from this branch with the EWDK, through the local Windows build script of qubes-builderv2. A SYSTEM task installed it in `C:\Windows\System32`: the loaded DLL is renamed, the new one copied, and the qube rebooted. The hashes were logged, and the stock DLL was restored afterwards.

The sha256 of `windows-utils.dll`:

- stock QWT 4.3.0-1: `e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20`
- this PR: `8e2f9deaec91ac34027ee838da6aaa0cb2cede9f6b8470de2d9dd35bfc66a728`

## Not covered

- Short-lived pipe clients that race the token capture under load. Only one client at a time was tested.
- Windows 10 and Windows Server, and a full QWT installer built from this branch.
- In one stock-agent run ([runs/pr19-pr11-dll-only-stock-agent-b.txt](runs/pr19-pr11-dll-only-stock-agent-b.txt)), the call of the administrator didn't start its handler. The same flake was seen with the stock DLL earlier, and a rerun passed. It isn't related to this change.

## Files

The run logs are in [runs/](runs/), and the scripts that made them are in this folder. [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md) hold the traces and the test summary written for the PR description.

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra. The record of the revision lists the models of the other steps.

Written with AI assistance.
