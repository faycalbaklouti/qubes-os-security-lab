# Round 2 (patch) responses, QubesOS/qubes-core-agent-windows#19

Critic: GPT 6.3 Astra (another family than the author, Claude Opus 5.5). Reviewed tree `6bc95868` (commit `80d57789`). Answered by Claude Opus 5.5 on 16 Dec after the resumed session; the revision is commit `1ee326f7`, tree `3c528710`.

`git diff --shortstat 02d51a15`: before this round 121 insertions, 30 deletions; after it 105 insertions, 30 deletions. The diff shrank; no new branch.

## Blocking

1. The commit promised the client's own account, but the agent passes a short name to qrexec-wrapper. Accepted, fixed in the owner (a). The commit message now says "For other clients, use the user name from the token the pipe server captured, taken the way qrexec-wrapper takes the name of the logged-on user", and states the limit: "qrexec-wrapper selects the account by name only, so a client that runs as a domain account with the same short name as the logged-on user gets the logged-on user's account." The Doxygen brief of `SetRequestUser()` now reads "Replace the user name of a request with the user name of the client that sent it, unless the client is SYSTEM", and the `@param request` sentence that promised the client's own account is gone. The PR body carries the same limit (FACTS.md).

2. The identification-level refusal had no behavioural test. Resolved by a live test, which showed the check guards nothing, so the check is removed (a: fixed in the owner by deleting a branch, no new branch). The live run on stock Qubes Windows Tools 4.3.0 (16 Dec 02:57 UTC, `e2e19/rv3-ident-cases.ps1`, test client `e2e19/rv3-ident.cs`):
   - Case I: the standard user `e2euser` waits on a pipe of its own, a SYSTEM client connects to it, and `ImpersonateNamedPipeClient()` gives `e2euser` SYSTEM's token (`S-1-5-18`) at identification level. Writing the request to the trigger pipe while impersonating it, with identification-level quality of service and dynamic tracking, fails with error 1346 (`ERROR_BAD_IMPERSONATION_LEVEL`), so no request reaches the agent. Windows refuses to pass an identification-level token of another account through the pipe, which is the way around the fix the removed comment described ("A client can hold an identification-level token of anyone who connected to a pipe of its own").
   - Case H: a client can still ask for identification-level quality of service for itself; the token the agent captures then names the client itself, so it can't name SYSTEM or another account.
   The check, its comment and the commit message's claim are gone. Cases H and I run in every arm of the new live run as their own section, apart from the account cases, so the proof shows what the final tree does with both.

## Non-blocking

- Keep the decision at the pipe boundary in `SetRequestUser()`: agreed, no change. `SetRequestUser()` owns the token and the impersonation; `PipeClientThread()` owns the request and the pipe client.
- Keep the token checks, the SYSTEM SID comparison, the impersonation, the refusal when the name lookup fails and the `exit()` when `RevertToSelf()` fails: agreed, kept.
- Drop the case-insensitive comparison and its log line: accepted (a). The name is now always replaced by the client's own, without a comparison. The request line that `PipeClientThread()` logs right after already prints the final user name, so no diagnostic is lost.
- `ReadClientString()` output contract: accepted (a). The comment now reads "Receives the null-terminated string. The caller initializes it to NULL and frees it, also on failure." `PipeClientThread()` already sets both fields to NULL, so no code changed.
- One disconnect in `cleanup` and the request-field termination in its own tracker note: agreed, kept as is.
- The commit message opened with the pipe permissions: accepted. It now opens with "Any local user of a Windows qube can have qrexec-agent start a program as SYSTEM or as another user, as the local end of a qrexec call that dom0 allows." and keeps the default-policy example.
- The refusal sentence combined two reasons: the identification-level part is gone with the check; the "(null)" refusal is its own sentence with its reason.
- The paragraph that narrated the implementation: accepted, replaced by "Validate both strings before use, and release the pipe client also when the request is refused."
- Evidence and scope: accepted. The live run is repeated on the new tree with the account cases A to G and the new cases H and I, in five arms (stock, `main` with windows-utils#11, this commit, `main` again, stock again). The domain-account case is named as untested in FACTS.md, and the PR links QubesOS/qubes-windows-utils#11 as the change it requires.

## Next

Round 3 is the shape round on tree `3c528710`, the tree that ships.
