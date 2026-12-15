TITLE (unchanged): qrexec-agent: don't let local users choose who runs the service handler [bug:low]

The `qrexec_trigger` named pipe is writable by Everyone, and requests on it specify which local account runs `qrexec-wrapper.exe`'s handler (`(null)` runs as `SYSTEM`). Once dom0 allows a call such as `qubes.NotifyTools`, any local user could run a handler under `SYSTEM` within the same Windows qube.

With this change, only `SYSTEM` clients may choose the handler account. Other clients have `request->UserName` replaced with the canonical account name from their pipe token (refusing `SecurityIdentification` tokens, and canonicalizing case so `CreatePipedProcessAsUser()`'s `wcscmp()` matches even without QubesOS/qubes-windows-utils#9). It also bounds and NUL-terminates the client strings and releases the pipe client reference on read-error paths.

Requires `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11.

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) running stock Qubes Windows Tools 4.3.0-1, with `qrexec-agent.exe` from this branch and `windows-utils.dll` from QubesOS/qubes-windows-utils#11 built with the EWDK and swapped in. A standard local user started `qrexec-client-vm.exe` and asked for the local handler of a permitted call to run as `(null)` or as the admin: with stock QWT the handler ran as `nt authority\system` and as `host\user`; with this branch both requests are mapped to the caller's own account (logged as `SetRequestUser: client 'e2euser' requested user '(null)', using the client's account`). The admin's own calls, SYSTEM clients, qubes.VMShell, qubes.Filecopy and the seamless GUI still work. Record, logs and hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7a5375e4b11c37f921f87034962d67ce1eed2e94/proofs/QubesOS__qubes-core-agent-windows__19/README.md

| local handler requested by a standard user | QWT 4.3.0 (`main`) | this branch |
|---|---|---|
| account `(null)` | runs as `nt authority\system` | mapped to the caller (`e2euser`) |
| account `user` (the admin) | runs as `host\user` | mapped to the caller (`e2euser`) |
| admin `user` asking for itself / a SYSTEM client asking for `(null)` | `host\user` / `nt authority\system` | unchanged |

The test account `e2euser` is not logged on, so a handler mapped to it can't start; the point is that it no longer runs as SYSTEM or as the admin. Not covered: a logged-on standard user calling for itself, Windows 10/Server, a full QWT installer from this branch.

TRACES_FROM: proofs/QubesOS__qubes-core-agent-windows__19/traces.md (tracker 7a5375e4; insert the collapsed blocks here)

<details><summary>Earlier harness check (mingw-w64 build of the agent's pipe code under Wine 10.0)</summary>

| Requested handler account | `main` | This branch |
|---|---|---|
| `(null)` | `(null)` (`SYSTEM` in `qrexec-wrapper`) | client's canonical account |
| `Administrator` | `Administrator` | client's canonical account |
| client's name in different case (`ROOT`) | unchanged spelling | canonicalized to `root` |

</details>

Fixes QubesOS/qubes-issues#11362

Written with AI assistance.
