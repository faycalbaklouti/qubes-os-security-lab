# Plan: QubesOS/qubes-core-agent-windows#19 (qrexec-agent), revision of 16 Dec 2026

Author: Claude Opus 5.5 (this lane's writer while Fable access is constrained).

## Problem

In a Windows qube, the `qrexec_trigger` pipe is writable by Everyone, and each request names the account that runs its local handler (`(null)` means SYSTEM). So once dom0 allows a call (`qubes.NotifyTools` to dom0 is allowed without asking), any local user can have any command line run as SYSTEM or as another user. This is a privilege escalation inside the qube, outside the Qubes threat model, hence `[bug:low]`. The posted head `4a00bf6d` (+134 -27, one commit, no review yet) fixes it with `QpsGetClientToken()` from our open QubesOS/qubes-windows-utils#11. Its subject is 74 characters (style-check FAIL, limit 60), it carries a `Co-authored-by: sisyphus-dev-ai` trailer, and its body has an "Also" paragraph for two changes outside the bug.

## The hunks of the posted diff

1. `SetRequestUser()`: the fix. The client token from the pipe server; identification-level tokens refused; SYSTEM clients keep the requested user; other clients get their own account name, taken with `GetUserName()` under impersonation as qrexec-wrapper does (fallback `LookupAccountSid()`), in its exact spelling (qrexec-wrapper compares with `wcscmp()`); an account literally named `(null)` refused.
2. `ReadClientString()`: reads the user name and the command line (it replaces two copies of the same size-then-string read) and refuses a size that is zero, odd, over `MAX_PATH_LONG_WSIZE` or a string without its terminating NUL. `SetRequestUser()` compares the user name, so it must be a valid string.
3. Terminating `service_name` and `target_domain` in the request. These are other fields, only logged here; the daemon validates them. Outside the bug.
4. Releasing the pipe client on the error paths (`clientConnected`). `main` leaks it on every error path already; the fix adds no error path a normal client takes. Outside the bug.

## Options

A. Keep the tree, rewrite only the commit message (subject under 60 characters, no trailer, no "Also"). No new build or live run (tree unchanged). Trade-off: hunks 3 and 4 stay, which the shape review and C1.6/C3.3 would flag as changes beyond the bug.
B. Drop hunks 3 and 4, keep 1 and 2, new commit message. Trade-off: a new tree, so an EWDK build and a new live run (stock, patched, stock again, normal use); about 10 lines less and one problem per commit. Hunks 3 and 4 go to a tracker note (non-security submissions are stopped, so no new PR).
C. Also shrink hunk 1 (drop the `GetUserName()` path, the `(null)` check or the identification-level check). Trade-off: smaller, but each part closes a way around the fix: the identification-level check stops a client that writes while impersonating an identification token of SYSTEM; `GetUserName()` matches the name qrexec-wrapper compares with; `(null)` is the name qrexec-wrapper maps to SYSTEM. Removing them weakens the fix the live run proved.

Maintainers' preference, with evidence: the repository guide (section 7) cites marmarek's "missing error check" reviews and omeg's reuse of the error helpers; the code skill (C1.6, C3.3, C3.7) asks for one problem per PR and no behaviour change beyond the bug; Ben (qubes-devel msg06014) asks for fewer, better PRs. No maintainer has commented on this PR.

Choice: B. Commit subject: `qrexec-agent: run a local client's handler as that client` (or shorter). No tests (the repository has none; CI builds only).

## Verification plan

EWDK build (Release, MSVC /W4 /WX) of the branch against windows-utils#11's head `69793a08`; live run in a Windows 11 qube with stock QWT 4.3.0 on Qubes OS 4.3.2: a standard local user asks for the handler to run as SYSTEM and as the admin; the admin asks for itself; a SYSTEM client asks for SYSTEM; stock, patched, stock again; normal use: qubes.VMShell, the boot-time qubes.NotifyTools call, a seamless GUI app.
