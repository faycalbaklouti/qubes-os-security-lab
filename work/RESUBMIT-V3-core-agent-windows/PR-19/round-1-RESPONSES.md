# Round 1 (plan) responses, QubesOS/qubes-core-agent-windows#19

Critic: GPT 6.3 Astra (another family than the author, Claude Opus 5.5). Its choice: B, amended to keep the cleanup.

## Blocking

1. Dropping hunk 4 leaks the pipe client on the new rejection paths: accepted. The refusals in `SetRequestUser()` and `ReadClientString()` are new error paths, so the release on every error path is part of the fix. Hunk 4 stays as posted (one release point in `cleanup`, guarded by `clientConnected`, and the existing disconnect before forwarding is unchanged). The live run sets the agent's `LogLevel` to 4 (debug) and shows the pipe server's `freeing client data` line for a refused client. Only hunk 3 is dropped.
2. An account name treated as proof of identity: rejected for a code change, kept as a stated limit. qrexec-wrapper's contract is a name: `CreatePipedProcessAsUser()` compares it with `GetUserName()` of the console session's token and otherwise calls `LogonUser(name, ".", ...)`, so a name selects either the logged-on user or the local account with that name. Local account names are unique on the machine, so for local accounts (the accounts QWT's `LogonUser(..., ".")` path supports) the handler runs as the client's own account; the live run records the identity the handler actually ran as (`whoami`) in every case. What isn't told apart is a domain account whose short name equals the logged-on user's name. On `main` any client picks any account, so this narrows the problem rather than leaving a new one; changing the wrapper to select by SID would change its interface and is outside this PR. The limit goes into the facts.
3. The verification can't tell correct selection from refusing everything: accepted. Every case records the handler's identity or the refusal: the logged-on admin asking for itself; the admin asking for `(null)` (stock: SYSTEM; fixed: the admin); a SYSTEM client asking for `(null)` and for the admin (SYSTEM may still choose); a standard user asking for `(null)` and for the admin (stock: SYSTEM and the admin; fixed: mapped to the standard user, logged); an account named `(null)` (fixed: refused, client released). Arms: stock QWT 4.3.0; upstream `main` agent with the windows-utils#11 DLL; this branch with the same DLL; upstream again (revert). Normal use: qubes.VMShell, the boot-time qubes.NotifyTools call, a seamless GUI app.

## Non-blocking

- Hunk 1 in the agent, reuse `QpsGetClientToken()`, keep the checks: agreed, kept as posted.
- Hunk 2 limit: agreed and kept. `MAX_PATH_LONG_WSIZE` is 32768 WCHARs, 65,536 bytes with the terminator; qrexec-client-vm sends `(wcslen + 1) * sizeof(WCHAR)` of strings taken from its own command line, which Windows caps at 32,767 characters, so every request it can send fits.
- Hunk 3: dropped; recorded as its own tracker note (`PR-19/TRACKER-NOTE-request-fields.md`), not folded in.
- Build scope: builderv2's local build script builds the whole solution (all targets), Release and Debug, `/W4 /WX`; windows-utils#11 at `69793a08` is named as the prerequisite with the revision tested.
- Plan wording points (S1/T1, S3/S6, T7 on "case-insensitively", "the live run proved", "No tests"): accepted for the texts that follow (commit message and facts); the commit message says the agent keeps the exact spelling qrexec-wrapper compares with.
- Commit subject: accepted, `qrexec-agent: restrict handler account selection to SYSTEM`. One commit, no trailer, no "Also" paragraph, the dependency line, `Fixes QubesOS/qubes-issues#11362`.
- PR body for D2.6: written by prose_writer.py from the facts after the shape round, with the bold testing fold above the trace folds.

Choice: B as amended: drop hunk 3 only; keep hunks 1, 2 and 4; new commit message; new build and live run with the cases above.

## Addendum (16 Dec, after the provenance check; the code changed after these answers)

The tracker history showed that part of the posted code came from a diff in the 4 Dec Gemini 4 Carbon review (see DECISION.md, "Who wrote the posted code"), so Claude Opus 5.5 rewrote those parts before the patch round. Two answers above change with it:

- Blocking point 1: the release is now one unconditional `QpsDisconnectClient()` call in `cleanup`, which every path reaches; the call before forwarding and the `clientConnected` flag are gone. Each client is still released exactly once, and a refused request still releases it.
- Non-blocking point on hunk 1: the `LookupAccountSidW()` fallback (and with it the domain buffer) is gone; when `GetUserNameW()` under impersonation fails, the request is refused. The `(null)` check now uses `wcscmp()`, the comparison qrexec-wrapper makes.

`git diff --shortstat 02d51a15`: first revision 131 insertions and 28 deletions; after the rewrite 121 and 30.
