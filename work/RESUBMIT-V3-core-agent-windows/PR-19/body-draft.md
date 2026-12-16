In a Windows qube, any local user can have qrexec-agent start a program as SYSTEM or as another user, as the local end of a qrexec call that dom0 allows. For example, the default policy allows `qubes.NotifyTools` to dom0 without asking. This stays inside the Windows qube, so it isn't a Qubes security issue.

The `qrexec_trigger` pipe is writable by Everyone, and each request names the account for that program. qrexec-wrapper starts the program as that account, and the name `(null)` means SYSTEM. qrexec-agent passes the name on without checking who sent the request.

With this change, only SYSTEM clients choose the account. For other clients, the agent uses the user name from the token the pipe server captured, which `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11 returns. It takes that name the same way qrexec-wrapper takes the name of the logged-on user. It refuses a client whose user name is `(null)`, because qrexec-wrapper treats that name as SYSTEM. Before using the user name and the command line, it checks their size and terminating NUL. It also releases the pipe client when it refuses a request.

One behaviour changes for the logged-on user: asking for `(null)` now gets a handler that runs as that user, not as SYSTEM.

One limit remains. qrexec-wrapper selects the account by name only, so a client that runs as a domain account with the same short name as the logged-on user gets the logged-on user's account.

<details><summary><strong>Testing and verification</strong></summary>

I replaced only `qrexec-agent.exe` and `windows-utils.dll`, built with the EWDK from this commit and QubesOS/qubes-windows-utils#11, in a Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2. Without this commit (stock, `main` with the windows-utils#11 DLL, and `main` again afterwards), the logged-on admin and a standard user got a SYSTEM handler by asking for `(null)` through `qubes.NotifyTools` to dom0. With this commit, only SYSTEM clients chose the account: the admin's requests ran as the admin, a standard user's went on under its own name, and an account named `(null)` was refused. `qubes.VMShell`, the boot-time call that advertise-tools makes as SYSTEM, and a Notepad window started with `qvm-run` worked in every run. I didn't test a logged-on standard user, a domain account, UAC on, Windows 10, or a full installer built from these branches.

Proof with all nine cases in the five runs, the scripts, the build logs and the binary hashes: PROOF_URL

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

The two request lines are cut after the user name. The full lines are on the proof page.

</details>

Requires: https://github.com/QubesOS/qubes-windows-utils/pull/11
Fixes QubesOS/qubes-issues#11362

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.
