# qubes-core-agent-windows#19, earlier head `4a00bf6d`: local users can no longer choose the account of a service handler

A standard local user can make the qrexec agent of stock Qubes Windows Tools run a service handler as SYSTEM or as the logged-on admin of the Windows qube. With head `4a00bf6d` of [the pull request](https://github.com/QubesOS/qubes-core-agent-windows/pull/19), the agent maps such a request to the caller's own account. The effect is confined to local accounts in the Windows qube. The test ran in a real Windows 11 qube on bare-metal Qubes OS 4.3.2.

[QubesOS/qubes-core-agent-windows#19](https://github.com/QubesOS/qubes-core-agent-windows/pull/19) is open on 18 December 2026. It was revised on 16 December 2026 to head `f4d2d685`, with a reworked change. The [record of that revision](../QubesOS__qubes-core-agent-windows__19-rev/README.md), which the PR description links, has its own runs in a Windows 11 qube.

## Result

| Caller, account asked for | stock QWT 4.3.0 | this PR |
|---|---|---|
| `e2euser`, `(null)` | **runs as SYSTEM** | mapped to `e2euser`, not started |
| `e2euser`, `user` | **runs as the admin** | mapped to `e2euser`, not started |
| `e2euser`, `E2EUSER` (own name, other case) | not started | canonicalized to `e2euser`, not started |
| admin `user`, `user` | runs as the admin | runs as the admin |
| SYSTEM client, `(null)` | runs as SYSTEM | runs as SYSTEM |

`e2euser` is a standard user and `user` is the logged-on admin. The last two rows are the regression checks. The marker file names SYSTEM as `nt authority\system` and the admin as `host\user`.

The agent log line for the first row is `SetRequestUser: client 'e2euser' requested user '(null)', using the client's account`. The second row logs the same line with `requested user 'user'`.

`e2euser` is not logged on, so a handler that is correctly mapped to `e2euser` cannot start. It no longer runs as SYSTEM or another user.

Raw logs:

- [`runs/pr19-before-stock-c.txt`](runs/pr19-before-stock-c.txt): stock, full script. [`runs/pr19-before.txt`](runs/pr19-before.txt) is an earlier stock run without the SYSTEM-client check.
- [`runs/pr19-after-pr19.txt`](runs/pr19-after-pr19.txt): this PR + windows-utils#11.
- [`runs/l7b-seq-pr19.txt`](runs/l7b-seq-pr19.txt): the swap with file hashes and service state.
- [`runs/reg-pr19/`](runs/reg-pr19/): regression log and screenshot.
- [`traces.md`](traces.md): the same traces as folded blocks, one per run.

## What was tested

Tested PR head: `4a00bf6d4b47e8a28547be688969aabf5f7bab5d` (base `02d51a15`, main). The PR needs [QubesOS/qubes-windows-utils#11](https://github.com/QubesOS/qubes-windows-utils/pull/11) for `QpsGetClientToken()`, so the test used both, with windows-utils#11 at head `69793a08ec158e7c373b49ba8b100b642ecc6b97`. The revision of windows-utils#11 of 16 December 2026 changes only two comments ([record](../QubesOS__qubes-windows-utils__11-rev/README.md)).

[`l7b-pr19.ps1`](l7b-pr19.ps1) runs inside the Windows qube as the admin user. It starts the stock `qrexec-client-vm.exe` as the standard user `e2euser`, with `Start-Process -Credential`. The client asks qrexec-agent to run the local handler of an `e2e.L7Echo` call under a chosen account. The handler runs `cmd.exe /c whoami > <MARKER>` to record which account ran it.

Two normal-use calls are checked too: the logged-on admin asking for its own account, and a SYSTEM client (a scheduled task) asking for the default `(null)` account.

Regression after the swap ([`l7b-reg.sh`](l7b-reg.sh), [`runs/reg-pr19/`](runs/reg-pr19/)): these all work.

- qubes.VMShell (`qvm-run --pass-io`)
- qubes.Filecopy into the qube
- the dom0 `qubes.NotifyTools` call at boot (agent log)
- an app in seamless GUI mode: Notepad via `qvm-run`, with a [full-screen capture](runs/reg-pr19/screen.png)

## Builds and install

`qrexec-agent.exe` from this PR and `windows-utils.dll` from windows-utils#11 were built with the EWDK through the local Windows build script of qubes-builderv2. It is the same build as in the [#20 record](../QubesOS__qubes-core-agent-windows__20/README.md), which has [`build-all.ps1`](../QubesOS__qubes-core-agent-windows__20/build-all.ps1) and [`variants.txt`](../QubesOS__qubes-core-agent-windows__20/variants.txt).

A SYSTEM scheduled task installed the two files over the stock ones ([`l7b-swap.ps1`](l7b-swap.ps1), [`doswap.ps1`](doswap.ps1)). The in-use `windows-utils.dll` is renamed first, then replaced. The qube was rebooted, and the hashes were logged before and after. Stock was restored the same way afterwards.

sha256 of the files:

- `qrexec-agent.exe`, stock QWT 4.3.0-1: `bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93`
- `qrexec-agent.exe`, PR build: `c315f177e666bd0b8b4bf5119360cc6988561deafe7da240265b52062323c675`
- `windows-utils.dll`, stock QWT 4.3.0-1: `e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20`
- `windows-utils.dll`, PR build: `db6b9fd7b20cb142e69e2f866226963a46e3537917be3b4529ce528330e4642c`

## Environment

- dom0: bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`. The boot_id is `2b9452b8-8c8e-474c-81a2-e988c10e27da`. There is no KSM in dom0, and the test measures pass or fail, not a timing or memory figure.
- Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457, created with qvm-create-windows-qube. It has the stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` from r4.3 current-testing, built from the PR bases core-agent-windows `02d51a1` and windows-utils `4bc6beb`.
- Accounts in the Windows qube: the admin account `user` is logged on. A second local account, `e2euser`, is a standard user and is not logged on.
- A Fedora 44 qube hosts the test service `e2e.L7Echo`. The policy is `e2e.L7Echo * <WINDOWS_QUBE> <FEDORA_QUBE> allow`, with the names of the two test qubes. In the logs these names end in `-win` and `-mgmt`.

## Not covered

- A standard user who is logged on in their own session and calls a service for themselves.
- Windows 10 and Server.
- A full QWT installer built from this branch. Only the two binaries were replaced.

Back-to-back calls sometimes fail to start their handler, with the stock agent too. In one run with the stock agent ([`runs/pr19-pr11-dll-only-stock-agent-b.txt`](runs/pr19-pr11-dll-only-stock-agent-b.txt)) and in the first stock run, the call of the admin for its own account did not start its handler. A rerun gave the expected result.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
