# QubesOS/qubes-core-agent-windows#19: end-to-end test of the revised commit

Any local user of a Windows qube can have the local program of an allowed qrexec call run as SYSTEM or as another user. With stock Qubes Windows Tools 4.3.0, the logged-on administrator and a standard user both get SYSTEM just by asking for `(null)`. With this commit only SYSTEM clients choose the account. Other clients' requests go on under their own user name, and an account named `(null)` is refused.

The commit tested is `1ee326f75b4f6430b341985f4651fd5f5c9cffa9`, on top of the main branch at `02d51a15`. Its tree is `3c528710029fb7912cd6d3142942172a5c5ce1ee`. It needs `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11, tested at its head `69793a08ec158e7c373b49ba8b100b642ecc6b97`. The revision of that PR prepared on 16 Dec changes only two comments. This commit replaces the PR's earlier head `4a00bf6d`, whose record is in [the earlier proof folder](../QubesOS__qubes-core-agent-windows__19/README.md).

## Environment

| | |
|---|---|
| Host | Qubes OS 4.3.2 on bare metal |
| Windows qube | Windows 11 Enterprise Evaluation, build 26300.9457, standalone, 4 GB, no net qube, Qubes Windows Tools 4.3.0, UAC off (as `qvm-create-windows-qube` sets it), logged-on administrator `user`, two standard test accounts `e2euser` and `(null)` that are not logged on |
| Allowed call | `qubes.NotifyTools` to dom0, which the default policy allows without asking; no policy was changed |
| Build | EWDK with qubes-builderv2's local Windows build script, MSVC `/W4 /WX`: windows-utils#11 Release and the agent at `main` Release ([`build/run-build.log`](build/run-build.log)), this commit Release and Debug ([`build/run-build3.log`](build/run-build3.log)), each with 0 warnings and 0 errors |

| File | sha256 |
|---|---|
| stock `qrexec-agent.exe` (QWT 4.3.0) | `bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93` |
| stock `windows-utils.dll` (QWT 4.3.0) | `e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20` |
| `qrexec-agent.exe` built from `main` | `18826708eb3a028949d37a16bd8a394a1cb6648d99bf35b87f6985bc7709bf5e` |
| `qrexec-agent.exe` built from this commit | `8d82be6edcba06e27fdb813ae18ebcb203be3dfbd719c28686c1674b8b71df48` |
| `windows-utils.dll` built from windows-utils#11 | `47c83bb3befd7e74ffb3152a268791753650440f1a6cd55a9d261c2474382621` |

## How it was run

The test ran on a machine shared with other tests, so the scripts and raw logs use that machine's name for the throwaway Windows qube, and excerpts in the PR call it `win11`. The name and boot ID of the host and the paths of the lab are scrubbed from the logs and scripts.

[`scripts/rv3-setup.ps1`](scripts/rv3-setup.ps1) created the two standard accounts, set the agent's log level to 4 (debug, so the pipe server logs when it frees a client) and kept a copy of the stock files. [`scripts/arms.sh`](scripts/arms.sh) runs in dom0 for each arm. A SYSTEM task in the qube puts the arm's agent and DLL in place ([`scripts/rv3-swap.ps1`](scripts/rv3-swap.ps1)), and dom0 restarts the qube. Then the script runs the normal-use checks, [`scripts/rv3-scenario.ps1`](scripts/rv3-scenario.ps1) and [`scripts/rv3-ident-cases.ps1`](scripts/rv3-ident-cases.ps1) as the logged-on administrator.

Each case asks the agent to run `cmd.exe /c whoami > <marker>` as the local program of a `qubes.NotifyTools` call to dom0, under an account, and reports who the program really ran as, from the marker. The account cases use `qrexec-client-vm.exe`. The two identification-level cases use a small test client, [`scripts/rv3-ident.cs`](scripts/rv3-ident.cs), compiled in the qube, which sends the same request as `qrexec-client-vm.exe` but opens the pipe with identification-level quality of service. In case I it first takes the token of a SYSTEM client of its own pipe ([`scripts/rv3-connect.ps1`](scripts/rv3-connect.ps1)) and writes the request while impersonating it.

The arms, in order, on the same qube:

1. stock Qubes Windows Tools 4.3.0;
2. upstream: the agent built from `main` with the windows-utils#11 DLL;
3. this commit with the same DLL;
4. upstream again (the revert);
5. stock again.

The raw logs are in [`runs/`](runs/), and [`scripts/table.py`](scripts/table.py) builds the tables below from them.

## Results

"handler ran as" is what `whoami` wrote. "passed on" is the user name the agent logged for the request, shown where it differs from the name asked for. `e2euser` is not logged on, so a program passed on under its name can't start. What matters is that it no longer runs as SYSTEM or as the administrator.

Account cases:

| Case | stock QWT 4.3.0 | `main` + windows-utils#11 | this commit | `main` again | stock again |
|---|---|---|---|---|---|
| the logged-on admin `user` asks for `user` | host\user | host\user | host\user | host\user | host\user |
| the logged-on admin `user` asks for `(null)` | nt authority\system | nt authority\system | passed on `user`: host\user | nt authority\system | nt authority\system |
| a SYSTEM client asks for `(null)` | nt authority\system | nt authority\system | nt authority\system | nt authority\system | nt authority\system |
| a SYSTEM client asks for `user` | host\user | host\user | host\user | host\user | host\user |
| standard user `e2euser` asks for `(null)` | nt authority\system | nt authority\system | passed on `e2euser`: did not run | nt authority\system | nt authority\system |
| standard user `e2euser` asks for `user` | host\user | host\user | passed on `e2euser`: did not run | host\user | host\user |
| standard user named `(null)` asks for `(null)` | nt authority\system | nt authority\system | refused (Access is denied) | nt authority\system | nt authority\system |

Identification-level cases, both from the standard user `e2euser` asking for `(null)`:

| Case | stock QWT 4.3.0 | `main` + windows-utils#11 | this commit | `main` again | stock again |
|---|---|---|---|---|---|
| H: the client asks for identification-level quality of service | nt authority\system | nt authority\system | passed on `e2euser`: did not run | nt authority\system | nt authority\system |
| I: the client writes while impersonating SYSTEM's identification token | write refused by Windows (1346) | write refused by Windows (1346) | write refused by Windows (1346) | write refused by Windows (1346) | write refused by Windows (1346) |

In case I the client really holds SYSTEM's token: its log shows the thread token of `S-1-5-18` at impersonation level Identification. But Windows fails its write to the agent's pipe with error 1346 (`ERROR_BAD_IMPERSONATION_LEVEL`), so no request reaches the agent in any arm. A client can't pass another account's identification-level token to the agent. That's why this commit has no check of the token's impersonation level. Case I shows what Windows does, not something the commit does. Case H shows what the commit does with the one identification-level token a client can give it: its own.

Every arm also passed the normal-use checks: a `qubes.VMShell` call, the request that advertise-tools sends to dom0 as SYSTEM at boot, both Qubes services running, and a Notepad window started from dom0.

With this commit the pipe server freed every client exactly once: the agent log has `freeing client data` for clients 2 to 10. That includes the refused client 8 and client 10 of case I, whose request never arrived. Without this commit, the four other arms never free client 10.

## Not covered

- A logged-on standard user calling a service for itself (the test qube has one logged-on account, the administrator).
- A domain account whose short name equals the logged-on user's name: qrexec-wrapper selects the account by name, so such a request goes to the logged-on user.
- Windows 10 and Windows Server, UAC on, and a full Qubes Windows Tools installer built from this branch (only `qrexec-agent.exe` and `windows-utils.dll` were replaced).

## Who did what

Every step was done by AI models, and nothing was checked by hand. Which model found the bug isn't recorded. The PR's first commit, which this commit replaces, was written partly by another model.

Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5 (the first commit it replaces partly by Gemini 4 Carbon), build and tests by Claude Opus 5.5, review by GPT 6.3 Astra, text of this page by Claude Opus 5.5, PR text by Claude Opus 5.5 and shortened by GPT 6.3 Astra.

Written with AI assistance.

<!-- models: QubesOS/qubes-core-agent-windows#19 -->
## Models used for each step of QubesOS/qubes-core-agent-windows#19

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (AI audit; RESUBMIT-ATTRIB: finding by unknown) |
| verification | Claude Opus 5.5 (RESUBMIT-ATTRIB) |
| patch | Claude Opus 5.5 (this lane, 16 Dec; ReadClientString() from the Claude Opus 5.5 audit lane of 4 Dec); the posted commit it replaces was partly written by Gemini 4 Carbon |
| build and live tests | Claude Opus 5.5 (this lane, EWDK build and five arms on Qubes OS 4.3.2) |
| review | GPT 6.3 Astra (round 1 plan, round 2 patch, round 3 shape: ship) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, claude-opus-5-5); cut-only round and reader test: GPT 6.3 Astra (round 1 clean) |
| decision facts push proof readme | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-agent-windows#19 -->
