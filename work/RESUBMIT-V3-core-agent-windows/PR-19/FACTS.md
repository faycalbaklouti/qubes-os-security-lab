# Facts: QubesOS/qubes-core-agent-windows#19 (revision of 16 Dec 2026)

Everything here is from the final commit `1ee326f75b4f6430b341985f4651fd5f5c9cffa9` (tree `3c528710`), its commit message, the build and the live run of that commit. Placement: V visible, T in the bold "Testing and verification" fold, F in a plain fold with decisive lines, P proof page only, X leave out. Write PROOF_URL where the proof link goes; the publisher replaces it.

Title: `qrexec-agent: restrict handler account selection to SYSTEM [bug:low]` (the commit subject plus the tag).

## What breaks (V, first sentence without code names)

- In a Windows qube, any local user can have qrexec-agent start a program as SYSTEM or as another user, as the local end of a qrexec call that dom0 allows.
- For example, the default policy allows `qubes.NotifyTools` to dom0 without asking.
- This stays inside the Windows qube, so it isn't a Qubes security issue (one clause).

## Cause (V, one or two sentences)

- The `qrexec_trigger` pipe is writable by Everyone, and each request names the account for that program; qrexec-wrapper starts the program as that account, and the name `(null)` means SYSTEM.
- qrexec-agent passes the name on without checking who sent the request.

## The change (V, behaviour terms)

- Only SYSTEM clients choose the account.
- For other clients, the agent uses the user name from the token the pipe server captured, which `QpsGetClientToken()` from QubesOS/qubes-windows-utils#11 returns. The name is taken the way qrexec-wrapper takes the name of the logged-on user.
- It refuses a client whose user name is `(null)`, because qrexec-wrapper treats that name as SYSTEM.
- It checks the size and terminating NUL of the user name and the command line before using them, and it releases the pipe client also when it refuses a request.
- Behaviour change a maintainer should know (V, one clause): the logged-on user asking for `(null)` now gets a handler running as that user, not as SYSTEM.

## Limit (V, one sentence)

- qrexec-wrapper selects the account by name only, so a client that runs as a domain account with the same short name as the logged-on user gets the logged-on user's account.

## Dependency (V, trailer line)

- `Requires: https://github.com/QubesOS/qubes-windows-utils/pull/11`

## Verification (T: the fold is these five sentences, one per fact, as written or shortened, never split into more sentences; then the proof line; nothing else)

1. Where: "I replaced only `qrexec-agent.exe` and `windows-utils.dll`, built with the EWDK from this commit and QubesOS/qubes-windows-utils#11, in a Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2."
2. Before: "Without this commit (stock, `main` with the windows-utils#11 DLL, and `main` again afterwards), the logged-on admin and a standard user got a SYSTEM handler by asking for `(null)` through `qubes.NotifyTools` to dom0."
3. After: "With this commit, only SYSTEM clients chose the account: the admin's requests ran as the admin, a standard user's went on under its own name, and an account named `(null)` was refused."
4. Normal use: "`qubes.VMShell`, the boot-time call that advertise-tools makes as SYSTEM, and a Notepad window started with `qvm-run` worked in every run."
5. Not tested: "I didn't test a logged-on standard user, a domain account, UAC on, Windows 10, or a full installer built from these branches."
6. The proof line: "Proof with all nine cases in the five runs, the scripts, the build logs and the binary hashes: PROOF_URL".

Proof page only (P), not in the body: the Release and Debug builds with MSVC `/W4 /WX` (0 warnings); the standard user is not logged on, so a handler passed on under its name doesn't start; the two identification-level cases (a client that asks for identification-level quality of service for itself, and a standard user that holds SYSTEM's identification token from its own pipe and cannot write the request while impersonating it: Windows refuses with error 1346); the pipe server frees every client once, refused ones included.

## Decisive lines (F, one plain fold; role names: the Windows qube is `win11`, its logged-on admin `user`, the standard user `e2euser`)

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

(The two request lines are cut after the user name; the full lines are on the proof page.)

## Trailer (V, last lines)

- `Requires: https://github.com/QubesOS/qubes-windows-utils/pull/11`
- `Fixes QubesOS/qubes-issues#11362`
- The disclosure sentence is added after your text by the lane; don't write one.

## Leave out (X)

- How the bug was found, the earlier heads and their proofs, the council rounds, the dropped request-field hunk, the removed identification-level check, lab and host names, model names, and the Doxygen comments.
