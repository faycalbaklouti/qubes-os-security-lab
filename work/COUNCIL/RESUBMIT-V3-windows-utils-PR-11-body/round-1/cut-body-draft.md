Any local account can connect to pipes such as qrexec-agent's `qrexec_trigger`. The server can't identify the sending account, so qrexec-agent trusts the user name in the request. A standard local user can therefore have a qrexec service handler run as SYSTEM or another local account.

 On the first read, the reader thread impersonates the client, keeps its token and reverts. If reverting fails, the process exits to avoid running the thread as the client. `QpsGetClientToken()` returns a duplicate token handle for the caller to close, or `ERROR_NO_TOKEN` if none was captured. The library closes its own copy along with the client's other resources. 

The reader thread captures the token because Windows uses the last message read to impersonate the pipe client. A PID can be reused after `qrexec-client-vm.exe` exits immediately after writing its request.

QubesOS/qubes-core-agent-windows#19 needs this PR to call the new function. This PR alone changes no behaviour.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1. I replaced only `windows-utils.dll`, with one built from this branch before two comments were reworded. With stock qrexec-agent, standard user `e2euser`'s request for `(null)` still ran as SYSTEM. The shell, file copy into the qube, `qubes.NotifyTools` and seamless Notepad still worked. The qrexec-agent from core-agent-windows#19 got `e2euser`'s token and used that account for both `(null)` and `user` requests. I tested one client at a time. I didn't test Windows 10, Windows Server or a full installer built from this branch. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Stock qrexec-agent:

```text
-- caller: e2euser (standard user, not logged on); requested handler user: '(null)'
   local handler ran as: nt authority\system
```

qrexec-agent from core-agent-windows#19:

```text
SetRequestUser: client 'e2euser' requested user '(null)', using the client's account
SetRequestUser: client 'e2euser' requested user 'user', using the client's account
```

</details>

Related to QubesOS/qubes-issues#11362

Written with AI assistance: Claude Opus 5.5 found the problem, wrote the patch (with the token access rights suggested by Gemini 4 Carbon in a review), built it, ran the tests in a Windows 11 qube on Qubes OS 4.3.2 and wrote this text; nothing was checked by hand.
