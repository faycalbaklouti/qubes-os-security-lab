Pipe servers such as `qrexec-agent`'s `qrexec_trigger` pipe accept connections from Everyone, but have no API to find out which local account sent a request. `qrexec-agent` needs this to stop non-SYSTEM local callers from choosing another account for the local service handler (QubesOS/qubes-issues#11362, fixed in QubesOS/qubes-core-agent-windows#19).

This adds `QpsGetClientToken()`, which captures the client's impersonation token with `ImpersonateNamedPipeClient()` when the reader thread first reads data from the pipe. Existing callers are unchanged, and `src/exec.c` is untouched, so this merges cleanly with #9.

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with stock Qubes Windows Tools 4.3.0-1 and `windows-utils.dll` from this branch (EWDK build) swapped in.

| Check | Result with this DLL |
|---|---|
| stock QWT 4.3.0 binaries on top of it: qubes.VMShell, file copy into the qube, dom0 `qubes.NotifyTools`, seamless Notepad | work |
| stock `qrexec-agent.exe`, handler accounts a standard user asks for | same as with the stock DLL (`(null)` still runs as `nt authority\system`): no change without a caller of the new API |
| `qrexec-agent.exe` from QubesOS/qubes-core-agent-windows#19, which calls `QpsGetClientToken()` | gets the standard user's token and maps both requests to that user |

Agent log with core-agent-windows#19 and this DLL:

```text
SetRequestUser: client 'e2euser' requested user '(null)', using the client's account
SetRequestUser: client 'e2euser' requested user 'user', using the client's account
```

The full before/after for the agent side is in QubesOS/qubes-core-agent-windows#19. One step in the regression log below, a copy from the Windows qube back to the Fedora qube, reported exit 0 but the check didn't find the file. That step was dropped from later runs and not investigated, so outgoing file copy isn't claimed here.

Not covered: short-lived pipe clients racing the token capture under load (one client at a time was tested), Windows 10/Server, and a full QWT installer built from this branch.

Full traces, scripts, the swap log and hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f5c12f3738c719185f32981b078440c6227b2237/proofs/QubesOS__qubes-windows-utils__11/README.md

<details><summary>Stock qrexec-agent with this DLL: handler accounts unchanged</summary>

```text
=== pr19 pr11-dll-only-stock-agent 2026-12-12T13:27:51Z (dom0: wps win11 -tag pr11-dll-only-stock-agent < l7b-pr19.ps1)
== pr11-dll-only-stock-agent 2026-12-12T13:27:53.1180981+00:00
qrexec-agent.exe sha256: bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93
windows-utils.dll sha256: 8e2f9deaec91ac34027ee838da6aaa0cb2cede9f6b8470de2d9dd35bfc66a728
qrexec-client-vm.exe sha256: d1e9b5f70c62b4e19da61a90ebc5c089ffc6d866d0f3070bcaa32ee1faa4392f
-- regression: admin user 'user' (logged on) calls with its own name
   qrexec-client-vm.exe fedora|test.Echo|user|C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-self.txt
   qrexec-client-vm exit code: 0
   local handler ran as: host\user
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
   log file: qrexec-agent-20261212-132619-5940.log
[20261212.132620.529-7144-I] PipeClientThread: Received request from client 1: domain 'dom0', service 'qubes.NotifyTools', user '(null)', local command '(null)', request id 0
[20261212.132753.839-6860-I] PipeClientThread: Received request from client 2: domain 'fedora', service 'test.Echo', user 'user', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-self.txt ', request id 1
[20261212.132755.097-6324-I] PipeClientThread: Received request from client 3: domain 'fedora', service 'test.Echo', user '(null)', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-_null_.txt ', request id 2
[20261212.132756.175-716-I] PipeClientThread: Received request from client 4: domain 'fedora', service 'test.Echo', user 'user', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-user.txt ', request id 3
[20261212.132757.257-588-I] PipeClientThread: Received request from client 5: domain 'fedora', service 'test.Echo', user 'E2EUSER', local command 'C:\Windows\System32\cmd.exe /c whoami > C:\Users\Public\l7-who-E2EUSER.txt ', request id 4
```

</details>

<details><summary>Regression with this DLL: VMShell, file copy, seamless Notepad</summary>

```text
=== regression pr11-dll 2026-12-12T13:28:23Z
--- qvm-run --pass-io win11 'ver' (qubes.VMShell)
Microsoft Windows [Version 10.0.26300.9457]
Microsoft Windows [Version 10.0.26300.9457]
--- qubes.Filecopy dom0->mgmt->win and file hashes (wps)
files in use:
  8e2f9deaec91ac34027ee838da6aaa0cb2cede9f6b8470de2d9dd35bfc66a728 windows-utils.dll
  bb07f808b4ec9c22223e9fdf8cb3a92aad1a21066fc46dc8c819c24fb77a3a93 qrexec-agent.exe
  dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24 gui-agent.exe
  d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42 open-url.exe
  b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca vm-file-editor.exe
  service QrexecAgent=Running
  service QubesGuiWatchdog=Running
--- qubes.Filecopy win->mgmt (qrexec-client-vm.exe from Windows)
C:\Windows\System32>echo regression-pr11-dll> C:\Users\Public\l7b-reg.txt & "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe" fedora qubes.Filecopy "C:\Program Files\Qubes Tools\qubes-rpc-services\file-sender.exe" C:\Users\Public\l7b-reg.txt & echo filecopy exit %ERRORLEVEL%& exit
filecopy exit 0
cat: /home/user/QubesIncoming/win11/l7b-reg.txt: No such file or directory
--- GUI: qvm-run win11 notepad (seamless window), full-screen capture
runs/reg-pr11-dll/screen.png (1024, 768) colours(64x48): 675
notepad pid=2200 title=l7b-reg.txt - Notepad
```

</details>

Related to QubesOS/qubes-issues#11362

Written with AI assistance.
