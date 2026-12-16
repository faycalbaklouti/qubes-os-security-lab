The pipe server serves pipes that any local account can connect to, such as qrexec-agent's `qrexec_trigger` pipe. The server has no way to find out which account sent the data it reads, so qrexec-agent trusts the user name written in the request. As a result, a standard local user can have a qrexec service handler run as SYSTEM or as another local account.

This change adds `QpsGetClientToken()`. The first time the reader thread reads data from a client, it impersonates that client, keeps the client's token and reverts. If reverting fails, the process exits, because otherwise the thread would keep running as the client. `QpsGetClientToken()` returns a duplicate of the token, and the caller closes it. If no token was captured it returns `ERROR_NO_TOKEN`. The library closes its own copy along with the client's other resources. No existing function or caller changes.

The token is taken in the reader thread because Windows impersonates a pipe client with the context of the last message read. I didn't identify the client by process ID: `qrexec-client-vm.exe` exits right after it writes its request, and a PID can be reused.

The caller is QubesOS/qubes-core-agent-windows#19, which needs this PR. On its own, this PR changes no behaviour.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1. I replaced only `windows-utils.dll`, with one built from this branch before two comments were reworded. With the stock qrexec-agent nothing changed: a request from the standard user `e2euser` for user `(null)` still ran as SYSTEM, and the shell, file copy into the qube, `qubes.NotifyTools` and seamless Notepad still worked. With the qrexec-agent from core-agent-windows#19, the agent got `e2euser`'s token and used that account for requests for both `(null)` and `user`. I only tested one client at a time, and I didn't test Windows 10, Windows Server or a full installer built from this branch. Full logs: PROOF_URL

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
