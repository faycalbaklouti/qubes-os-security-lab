In a Windows qube, any local user can have qrexec-agent run the local handler of a call that dom0 allows as SYSTEM or another user. The default policy allows `qubes.NotifyTools` to dom0 without asking. This stays inside the Windows qube, so it isn't a Qubes security issue.

Everyone can write to the `qrexec_trigger` pipe. Each request names the handler account. qrexec-wrapper runs the handler as that account, with `(null)` meaning SYSTEM. qrexec-agent passes the name on without checking who sent the request.

Only SYSTEM clients can now choose the account. For other clients, the agent uses the user name from the pipe server's captured token, returned by `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11. It reads the name as qrexec-wrapper reads the logged-on user's name. It refuses clients whose user name is `(null)`. It checks the size and terminating NUL of both fields before use. It releases the pipe client even on refusal.

When the logged-on user requests `(null)`, the handler now runs as that user, not as SYSTEM.

 qrexec-wrapper matches accounts by name alone, so a domain account with the same short name as the logged-on user gets that user's account.

<details><summary><strong>Testing and verification</strong></summary>

I replaced only `qrexec-agent.exe` and `windows-utils.dll`, built with the EWDK from this commit and QubesOS/qubes-windows-utils#11, in a Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2. Without this commit (stock, `main` with the windows-utils#11 DLL, and `main` again afterwards), the logged-on admin and a standard user got a SYSTEM handler by asking for `(null)` through `qubes.NotifyTools` to dom0. With this commit, only SYSTEM clients chose the account: the admin's requests ran as the admin, a standard user's went on under its own name, and an account named `(null)` was refused. `qubes.VMShell`, the boot-time call that advertise-tools makes as SYSTEM, and a Notepad window started with `qvm-run` worked in every run. I didn't test a logged-on standard user, a domain account, UAC on, Windows 10, or a full installer built from these branches.

Proof: all nine cases across five runs, scripts, build logs and binary hashes: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

In the Windows qube `win11`, `user` is the logged-on admin and `e2euser` is a standard user.

Stock Qubes Windows Tools 4.3.0:

```
-- B-self-null : caller 'user' (the logged-on admin) asks for '(null)'
   handler ran as: nt authority\system
-- E-std-null : caller 'e2euser' (standard user, not logged on) asks for '(null)'
   handler ran as: nt authority\system
-- F-std-user : caller 'e2euser' (standard user, not logged on) asks for 'user'
   handler ran as: host\user
```

This commit:

```
-- B-self-null : caller 'user' (the logged-on admin) asks for '(null)'
   handler ran as: host\user
-- E-std-null : caller 'e2euser' (standard user, not logged on) asks for '(null)'
   handler did not run (no marker after 20 s)
-- G-nullname-null : caller '(null)' (standard user, not logged on) asks for '(null)'
   handler did not run (no marker after 20 s)
[20261216.031440.236-7224-I] PipeClientThread: Received request from client 3: domain 'dom0', service 'qubes.NotifyTools', user 'user', ...
[20261216.031448.085-8072-I] PipeClientThread: Received request from client 6: domain 'dom0', service 'qubes.NotifyTools', user 'e2euser', ...
[20261216.031530.494-2212-E] PipeClientThread: checking client identity failed with error 0x5: Access is denied.
```

Both request lines are cut after the user name; the proof page has the full lines.

</details>

Requires: https://github.com/QubesOS/qubes-windows-utils/pull/11
Fixes QubesOS/qubes-issues#11362

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.
