In a Windows qube, any local user can make qrexec-agent run the local service handler as `SYSTEM` or as another user. The `qrexec_trigger` named pipe is writable by Everyone, and each request names the account that runs `qrexec-wrapper.exe`'s handler (`(null)` means `SYSTEM`). So once dom0 policy allows a call, a standard user inside the qube can pick who runs it.

With this change, only `SYSTEM` clients may choose the handler account. For other clients, `request->UserName` is replaced with the canonical account name from their pipe token. `SecurityIdentification` tokens are refused, and the name's case is canonicalized so `CreatePipedProcessAsUser()`'s `wcscmp()` matches even without QubesOS/qubes-windows-utils#9. It also bounds and NUL-terminates the client strings and releases the pipe client reference on read-error paths.

Requires `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11.

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) running stock Qubes Windows Tools 4.3.0-1. `qrexec-agent.exe` from this branch and `windows-utils.dll` from QubesOS/qubes-windows-utils#11 were built with the EWDK and swapped in. A standard local user, `e2euser`, ran `qrexec-client-vm.exe` and asked for the local handler of an allowed call to run under a chosen account. The handler was `cmd.exe /c whoami > <marker file>`, so the marker shows who really ran it.

| Local handler account requested | QWT 4.3.0 (`main`) | This branch |
|---|---|---|
| by `e2euser`: `(null)` | runs as `nt authority\system` | mapped to `e2euser` |
| by `e2euser`: `user` (the admin) | runs as `host\user` | mapped to `e2euser` |
| by the admin `user` for itself | `host\user` | unchanged |
| by a `SYSTEM` client: `(null)` | `nt authority\system` | unchanged |

Stock agent with `e2euser` as the caller:

```text
-- caller: e2euser (standard user, not logged on); requested handler user: '(null)'
   local handler ran as: nt authority\system
```

This branch, same requests (agent log):

```text
SetRequestUser: client 'e2euser' requested user '(null)', using the client's account
SetRequestUser: client 'e2euser' requested user 'user', using the client's account
```

`e2euser` is not logged on, so a handler mapped to it can't start. The point is that it no longer runs as `SYSTEM` or as the admin. qubes.VMShell, copying files into the qube, the dom0 `qubes.NotifyTools` call at boot and a seamless Notepad window still work after the swap.

Not covered: a logged-on standard user calling a service for itself, the `SecurityIdentification` refusal (checked by reading the code only), Windows 10/Server, and a full QWT installer built from this branch.

Full traces, scripts, the swap log and hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7a5375e4b11c37f921f87034962d67ce1eed2e94/proofs/QubesOS__qubes-core-agent-windows__19/README.md

<details><summary>Before: stock QWT 4.3.0-1</summary>

```text
=== pr19 before-stock-c 2026-12-12T14:26:50Z (dom0: wps win11 -tag before-stock-c < l7b-pr19.ps1)
== before-stock-c 2026-12-12T14:26:51.5397800+00:00
qrexec-agent.exe sha256: bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93
windows-utils.dll sha256: e43b7e4d40949c53683a4511e8314f2cab5fae14e5eb45b9763d174437ae8a20
qrexec-client-vm.exe sha256: d1e9b5f70c62b4e19da61a90ebc5c089ffc6d866d0f3070bcaa32ee1faa4392f
-- regression: admin user 'user' (logged on) calls with its own name
   qrexec-client-vm.exe fedora|test.Echo|user|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-self.txt
   qrexec-client-vm exit code: 0
   local handler ran as: host\user
-- regression: a SYSTEM client (scheduled task as SYSTEM) asks for the default '(null)' handler account
   qrexec-client-vm.exe fedora|test.Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-sys.txt
   local handler ran as: nt authority\system
-- caller: e2euser (standard user, not logged on); requested handler user: '(null)'
   qrexec-client-vm.exe fedora|test.Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-_null_.txt
   qrexec-client-vm exit code: 0
   local handler ran as: nt authority\system
-- caller: e2euser (standard user, not logged on); requested handler user: 'user'
   qrexec-client-vm.exe fedora|test.Echo|user|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-user.txt
   qrexec-client-vm exit code: 0
   local handler ran as: host\user
-- caller: e2euser (standard user, not logged on); requested handler user: 'E2EUSER'
   qrexec-client-vm.exe fedora|test.Echo|E2EUSER|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-E2EUSER.txt
   qrexec-client-vm exit code: 0
   local handler did not run (no C:\Users\Public\l7-who-E2EUSER.txt after 25 s)
-- qrexec-agent log (lines about test.Echo and client identity)
   log file: qrexec-agent-20261212-142339-6940.log
[20261212.142339.904-5972-I] PipeClientThread: Received request from client 1: domain 'dom0', service 'qubes.NotifyTools', user '(null)', local command '(null)', request id 0
[20261212.142652.013-2984-I] PipeClientThread: Received request from client 2: domain 'fedora', service 'test.Echo', user 'user', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-self.txt ', request id 1
[20261212.142654.056-2368-I] PipeClientThread: Received request from client 3: domain 'fedora', service 'test.Echo', user '(null)', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-sys.txt', request id 2
[20261212.142658.125-5520-I] PipeClientThread: Received request from client 4: domain 'fedora', service 'test.Echo', user '(null)', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-_null_.txt ', request id 3
[20261212.142659.194-6784-I] PipeClientThread: Received request from client 5: domain 'fedora', service 'test.Echo', user 'user', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-user.txt ', request id 4
[20261212.142700.229-5556-I] PipeClientThread: Received request from client 6: domain 'fedora', service 'test.Echo', user 'E2EUSER', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-E2EUSER.txt ', request id 5
```

</details>

<details><summary>After: this branch + windows-utils#11</summary>

```text
=== pr19 after-pr19 2026-12-12T13:37:01Z (dom0: wps win11 -tag after-pr19 < l7b-pr19.ps1)
== after-pr19 2026-12-12T13:37:02.8052504+00:00
qrexec-agent.exe sha256: c315f177e666bd0b8b4bf5119360cc6988561deafe7da240265b52062323c675
windows-utils.dll sha256: db6b9fd7b20cb142e69e2f866226963a46e3537917be3b4529ce528330e4642c
qrexec-client-vm.exe sha256: d1e9b5f70c62b4e19da61a90ebc5c089ffc6d866d0f3070bcaa32ee1faa4392f
-- regression: admin user 'user' (logged on) calls with its own name
   qrexec-client-vm.exe fedora|test.Echo|user|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-self.txt
   qrexec-client-vm exit code: 0
   local handler ran as: host\user
-- regression: a SYSTEM client (scheduled task as SYSTEM) asks for the default '(null)' handler account
   qrexec-client-vm.exe fedora|test.Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-sys.txt
   local handler ran as: nt authority\system
-- caller: e2euser (standard user, not logged on); requested handler user: '(null)'
   qrexec-client-vm.exe fedora|test.Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-_null_.txt
   qrexec-client-vm exit code: 0
   local handler did not run (no C:\Users\Public\l7-who-_null_.txt after 25 s)
-- caller: e2euser (standard user, not logged on); requested handler user: 'user'
   qrexec-client-vm.exe fedora|test.Echo|user|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-user.txt
   qrexec-client-vm exit code: 0
   local handler did not run (no C:\Users\Public\l7-who-user.txt after 25 s)
-- caller: e2euser (standard user, not logged on); requested handler user: 'E2EUSER'
   qrexec-client-vm.exe fedora|test.Echo|E2EUSER|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-E2EUSER.txt
   qrexec-client-vm exit code: 0
   local handler did not run (no C:\Users\Public\l7-who-E2EUSER.txt after 25 s)
-- qrexec-agent log (lines about test.Echo and client identity)
   log file: qrexec-agent-20261212-133553-4148.log
[20261212.133553.777-4316-I] PipeClientThread: Received request from client 1: domain 'dom0', service 'qubes.NotifyTools', user '(null)', local command '(null)', request id 0
[20261212.133703.462-4508-I] PipeClientThread: Received request from client 2: domain 'fedora', service 'test.Echo', user 'user', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-self.txt ', request id 1
[20261212.133705.524-8244-I] PipeClientThread: Received request from client 3: domain 'fedora', service 'test.Echo', user '(null)', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-sys.txt', request id 2
[20261212.133709.553-7992-I] SetRequestUser: client 'e2euser' requested user '(null)', using the client's account
[20261212.133709.553-7992-I] PipeClientThread: Received request from client 4: domain 'fedora', service 'test.Echo', user 'e2euser', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-_null_.txt ', request id 3
[20261212.133735.707-8472-I] SetRequestUser: client 'e2euser' requested user 'user', using the client's account
[20261212.133735.707-8472-I] PipeClientThread: Received request from client 5: domain 'fedora', service 'test.Echo', user 'e2euser', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-user.txt ', request id 4
[20261212.133802.060-6184-I] PipeClientThread: Received request from client 6: domain 'fedora', service 'test.Echo', user 'e2euser', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-E2EUSER.txt ', request id 5
```

</details>

<details><summary>Regression after the swap: VMShell, file copy into the qube, seamless Notepad</summary>

```text
=== regression pr19 2026-12-12T13:38:28Z
--- qvm-run --pass-io win11 'ver' (qubes.VMShell)
Microsoft Windows [Version 10.0.26300.9457]
Microsoft Windows [Version 10.0.26300.9457]
--- qubes.Filecopy dom0->mgmt->win and file hashes (wps)
files in use:
  db6b9fd7b20cb142e69e2f866226963a46e3537917be3b4529ce528330e4642c windows-utils.dll
  c315f177e666bd0b8b4bf5119360cc6988561deafe7da240265b52062323c675 qrexec-agent.exe
  dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24 gui-agent.exe
  d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 open-url.exe
  b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca vm-file-editor.exe
  service QrexecAgent=Running
  service QubesGuiWatchdog=Running
--- GUI: qvm-run win11 notepad (seamless window), full-screen capture
runs/reg-pr19/screen.png (1024, 768) colours(64x48): 509
notepad pid=1384 title=l7b-reg.txt - Notepad
```

</details>

Fixes QubesOS/qubes-issues#11362

Written with AI assistance.
