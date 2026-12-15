TITLE (unchanged): pipe-server: let the server identify its clients [bug:low]

Pipe servers such as `qrexec-agent`'s `qrexec_trigger` pipe accept connections from Everyone, but currently have no API to identify which local account sent a request. `qrexec-agent` needs this to keep non-SYSTEM local callers from choosing another account for the local service handler (QubesOS/qubes-issues#11362).

This adds `QpsGetClientToken()`, capturing the client's impersonation token via `ImpersonateNamedPipeClient()` when the reader thread first reads data from the pipe. Existing callers are unchanged, and `src/exec.c` is untouched so this merges cleanly with #9.

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with stock Qubes Windows Tools 4.3.0-1 and `windows-utils.dll` from this branch (EWDK build) swapped in. With the stock QWT binaries on top of the new DLL nothing changes: qrexec services, qubes.Filecopy, the dom0 `qubes.NotifyTools` call and the seamless GUI work, and handler accounts behave exactly as before. With `qrexec-agent.exe` from QubesOS/qubes-core-agent-windows#19, `QpsGetClientToken()` returns the calling standard user's token and the agent maps its `(null)` and `user` requests to that user instead of SYSTEM or the admin. Record, logs and hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f5c12f3738c719185f32981b078440c6227b2237/proofs/QubesOS__qubes-windows-utils__11/README.md

Not covered: short-lived pipe clients racing the token capture under load (one client at a time was tested), Windows 10/Server, a full QWT installer from this branch.

TRACES_FROM: proofs/QubesOS__qubes-windows-utils__11/traces.md (tracker f5c12f37; insert the collapsed blocks here)

Related to QubesOS/qubes-issues#11362

Written with AI assistance.
