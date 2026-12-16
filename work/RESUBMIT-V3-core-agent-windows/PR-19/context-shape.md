# Context for the shape round: QubesOS/qubes-core-agent-windows#19 (qrexec-agent)

The artifact is the commit as it would be pushed (`git format-patch` against `main` `02d51a15`), commit `1ee326f7`, tree `3c528710029fb7912cd6d3142942172a5c5ce1ee`. It replaces the PR's only commit `4a00bf6d` (+134 -27, no review by a maintainer yet). This tree is +105 -30.

What the bug is: in a Windows qube the `qrexec_trigger` pipe is writable by Everyone, and each request names the account for the local program of a qrexec call (`(null)` means SYSTEM). qrexec-agent passes that name to qrexec-wrapper without checking who sent the request, so once dom0 allows the call (`qubes.NotifyTools` to dom0 is allowed by the default policy without asking) any local user can have a program run as SYSTEM or as another user. It stays inside the qube, so it is a bug, not a Qubes security issue (`[bug:low]`). Fixes QubesOS/qubes-issues#11362. It needs `QpsGetClientToken()` from our QubesOS/qubes-windows-utils#11 (head `69793a08`; its 16 Dec revision changes only two comments).

What changed since the patch round (round 2, tree `6bc95868`, +121 -30), answered in round-2/RESPONSES.md:
- Removed the identification-level check. A live test showed what it guarded can't happen: a standard user that holds SYSTEM's token at identification level (taken from a SYSTEM client of its own pipe) can't write a request to the trigger pipe while impersonating it; Windows fails the write with error 1346 (`ERROR_BAD_IMPERSONATION_LEVEL`) on every build. A client that asks for identification-level quality of service for itself gives the agent a token that names the client itself, which the agent then passes on under the client's own name (case H below).
- Removed the case-insensitive comparison and its log line: the client's name now always replaces the requested one. The request line `PipeClientThread()` logs right after shows the final user name.
- Doxygen: `SetRequestUser()` now says it replaces the user name of a request with the client's user name; `ReadClientString()` says the caller initializes the output to NULL and frees it, also on failure.
- New commit message (opens with the user-visible problem, states the domain-account limit, no identification-level claim, no tool trailer). `style-check --kind commit-msg`: 0 failures, 0 warnings.

Owner and reuse: `PipeClientThread()` reads each request and holds the pipe client until it forwards the request; `SetRequestUser()` decides the account while the client's token is available; `ReadClientString()` replaces two copies of the same size-then-string read on `main`. Reused: `QpsGetClientToken()`, `QpsRead()`, `QpsDisconnectClient()` (now once, in `cleanup`, which every path reaches), `win_perror()`/`win_perror2()`, `MAX_PATH_LONG_WSIZE`. The name is taken with `GetUserNameW()` under `ImpersonateLoggedOnUser()`, the way windows-utils `GetLoggedOnUserToken()` takes the logged-on user's name for qrexec-wrapper's comparison.

Live run of exactly this tree on Qubes OS 4.3.2 (bare metal, KSM off), Windows 11 qube with stock Qubes Windows Tools 4.3.0, UAC off, logged-on admin `user`, standard accounts `e2euser` and `(null)` not logged on. EWDK build of this commit, Release and Debug, MSVC `/W4 /WX`: 0 warnings, 0 errors. Arms on the same qube: stock; `main` with the windows-utils#11 DLL; this commit with the same DLL; then `main` and stock again (the revert arms reuse the binaries of the first two). "passed on" is the user name the agent logged for the request when it differs from the one asked for.

| Case | stock QWT 4.3.0 | `main` + windows-utils#11 | this commit |
|---|---|---|---|
| admin `user` asks for `user` | host\user | host\user | host\user |
| admin `user` asks for `(null)` | nt authority\system | nt authority\system | passed on `user`: host\user |
| SYSTEM asks for `(null)` | nt authority\system | nt authority\system | nt authority\system |
| SYSTEM asks for `user` | host\user | host\user | host\user |
| `e2euser` asks for `(null)` | nt authority\system | nt authority\system | passed on `e2euser`: did not run (not logged on) |
| `e2euser` asks for `user` | host\user | host\user | passed on `e2euser`: did not run |
| account `(null)` asks for `(null)` | nt authority\system | nt authority\system | refused (Access is denied) |
| H: `e2euser`, identification-level quality of service, asks for `(null)` | nt authority\system | nt authority\system | passed on `e2euser`: did not run |
| I: `e2euser` writes while impersonating SYSTEM's identification token | write refused by Windows (1346) | write refused by Windows (1346) | write refused by Windows (1346) |

With this commit the pipe server freed every client exactly once (clients 2 to 10, the refused and the failed-write ones included). Normal use passed in every arm: `qubes.VMShell`, the boot-time `qubes.NotifyTools` request that advertise-tools sends as SYSTEM, both Qubes services running, Notepad started with `qvm-run` in the qube's window.

Repository facts: no unit tests or fixtures (repository guide, section 3); CI only builds. Callers of qrexec-client-vm in Qubes Windows Tools: advertise-tools (SYSTEM, `(null)`), the Send To shortcuts (the logged-on user, `%USERNAME%`), and `update-time.bat` (run from a SYSTEM service).

`style-check --kind shape`: 0 failures, 1 warning (size, 135 changed non-test lines; the reason: the token and its SYSTEM check, the name under impersonation, the `(null)` refusal, the string checks that replace two copies of the read, the release on the refusal paths, and the file's Doxygen comments for the two new functions).
