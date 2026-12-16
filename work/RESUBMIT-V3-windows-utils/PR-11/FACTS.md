# Facts: QubesOS/qubes-windows-utils#11, `pipe-server: let the server identify its clients` [bug:low]

Not a security PR under the Qubes threat model: the problem stays inside one Windows qube.

## Symptom

- The library's pipe server (`Qps*` in `src/pipe-server.c`) serves pipes that any local account may connect to, such as qrexec-agent's `qrexec_trigger` pipe, which `qrexec-client-vm.exe` writes its requests to.
- The server has no API to find out which local account sent the data it reads. So qrexec-agent believes the user name written in the request, and a standard local user can have a qrexec service handler run as SYSTEM (`(null)`) or as another local account (QubesOS/qubes-issues#11362).
- The agent side is QubesOS/qubes-core-agent-windows#19 (ours, open), which calls the new function to replace the requested account with the client's own. That PR needs this one.

## Who is affected, when

Windows qubes with Qubes Windows Tools that have more than one local account (or run untrusted programs under a standard account). Inside the qube only.

## The change (one commit, `include/pipe-server.h` +8, `src/pipe-server.c` +37)

- `QpsReaderThread()`, when it reads data from a client and has no token for it yet, calls `ImpersonateNamedPipeClient()` on the client's pipe, opens the thread token (`OpenThreadToken(..., TOKEN_QUERY | TOKEN_IMPERSONATE, TRUE, ...)`) and calls `RevertToSelf()`; the process exits if `RevertToSelf()` fails, because the thread would keep running as the client (the file already exits on an allocation failure).
- The token is kept in the client's `PIPE_CLIENT` and closed in `QpsReleaseClient()` with the client's other resources.
- New export `QpsGetClientToken(Server, ClientId, &Token)`: returns a duplicate of the token handle (the caller closes it), `ERROR_NO_TOKEN` if none was captured, `ERROR_NOT_CONNECTED` for an unknown client. It is written like `QpsGetClientData()`.
- No existing function, caller or exported signature changes; `src/exec.c` isn't touched.

## Why this design

- Windows impersonates a pipe client with the security context of the last message read, so the reader thread, the only code that reads the client's pipe, is where the token can be taken. It keeps the first token it gets for the connection.
- The caller gets a duplicate so its handle stays valid after the client disconnects and the library closes its own.
- `TOKEN_IMPERSONATE` is needed because the agent (#19) impersonates the token and calls `GetUserNameW()`, the way qrexec-wrapper gets the logged-on user's name for its comparison; `TOKEN_QUERY` lets it check the impersonation level and the SID.
- Rejected: identifying the client by process ID (`GetNamedPipeClientProcessId()`): `qrexec-client-vm.exe` writes its request and exits at once, and a PID can be reused.

## Verification (12 Dec, on the posted tree `c57ef1d9`; this branch differs from it only in two comments)

- Where: Windows 11 Enterprise Evaluation 10.0.26300 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), stock Qubes Windows Tools 4.3.0-1, with `windows-utils.dll` built from this tree with the EWDK swapped into `C:\Windows\System32`; stock DLL restored afterwards. Admin `user` logged on, standard user `e2euser` not logged on.
- Stock QWT binaries with this DLL still work: qubes.VMShell, file copy into the qube, dom0 `qubes.NotifyTools`, seamless Notepad.
- Stock qrexec-agent with this DLL: no behaviour change (no caller of the new function yet). Decisive line from the run:

```text
-- caller: e2euser (standard user, not logged on); requested handler user: '(null)'
   local handler ran as: nt authority\system
```

- qrexec-agent from core-agent-windows#19 at its 12 Dec head `4a00bf6d` (not its later revision) with this DLL: the agent gets the standard user's token and uses that account for both requests. Decisive lines from the agent log:

```text
SetRequestUser: client 'e2euser' requested user '(null)', using the client's account
SetRequestUser: client 'e2euser' requested user 'user', using the client's account
```

- Proof page (full logs, scripts, swap log, hashes, models per step): PROOF_URL

## Body layout

- Visible: what and why, for the maintainer. Then a bold `<details><summary><strong>Testing and verification</strong></summary>` fold with three to five sentences and the proof link, then one plain fold with the decisive lines above.

## Limits, untested

- Only one client at a time was tested; short-lived clients racing the token capture under load were not.
- Not tested on Windows 10 or Windows Server, and no full QWT installer was built from this branch.
- In the regression run, a file copy from the Windows qube back to a Fedora qube reported exit 0 but the file was not found on the other side; not investigated, so outgoing file copy isn't claimed.

## References

- QubesOS/qubes-issues#11362 (the problem; this PR alone doesn't fix it, so `Related to`, not `Fixes`)
- QubesOS/qubes-core-agent-windows#19 (the caller)
