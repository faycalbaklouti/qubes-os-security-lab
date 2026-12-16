# QubesOS/qubes-core-agent-windows#19: decision (lane RESUBMIT-V3-core-agent-windows, 16 Dec 2026)

Decision: **rewrite the parts of the fix that a Gemini model wrote, drop one unrelated hunk, rewrite the commit message.** One commit, written by Claude Opus 5.5 (this lane's writer while Fable access is constrained). New tree `6bc95868`, so a new EWDK build and a new live run with cases that tell the outcomes apart.

## State of the PR (snapshot 2026-12-15T23:51Z; PR updated 12 Dec 19:39 UTC)

- Head `4a00bf6d`, one commit on `main` `02d51a15` (unchanged), +134 -27 in `src/qrexec-agent/qrexec-agent.c`. No review, no comment. Requires QubesOS/qubes-windows-utils#11 (ours, open, no review, head `69793a08`).
- Kind `[bug:low]`: a privilege escalation inside the Windows qube, outside the Qubes threat model.
- The commit subject is 74 characters (style-check FAIL above 60), the message has a `Co-authored-by: sisyphus-dev-ai` trailer and an "Also" paragraph.

## Who wrote the posted code (checked 16 Dec)

- RESUBMIT-ATTRIB: lane S7 (Claude Opus 5.5) wrote 57 of the 78 distinct added lines on 4 Dec; the commit was made on 10 Dec in a session that ran on Gemini 4 Carbon.
- The tracker history settles the rest (`prov19/` in this lane): S7's patch as published on 4 Dec (`ba340c45`, `patches/verified/saturation/s7-windows-tools-pvdrivers/qubes-core-agent-windows.patch`) differs from the posted commit only in the 5-line "canonical spelling" block. But the Gemini 4 Carbon review of the same day (`verification/verified-patches/saturation/reviews/14-gemini-review-s7-qwt-and-pvdrivers.md`) carries a diff with the code S7's published version then took over: the `MAX_PATH` domain buffer, the `gotName` flag with the `ImpersonateLoggedOnUser()`/`GetUserNameW()` block and its `LookupAccountSidW()` fallback, the `_wcsicmp()` comparisons and the `clientConnected` release.
- So part of the posted code was written by a Gemini model, and under the 14 Dec rule it gets an Opus rewrite before it goes out. `ReadClientString()` is in S7's own 4 Dec patch (the review only mentions it) and stays.

## What this lane wrote (Claude Opus 5.5)

- `SetRequestUser()`, written again: the client's name comes only from `GetUserNameW()` under impersonation, which is how qrexec-wrapper's `GetLoggedOnUserToken()` gets the logged-on user's name; when that fails the request is refused (no `LookupAccountSidW()` fallback, so no domain buffer and no flag). The `(null)` check uses `wcscmp()`, the comparison qrexec-wrapper makes. The name is replaced whenever its spelling differs, with a log line only when it is a different account.
- `PipeClientThread()`: the client is released once, in `cleanup`, which every path reaches; the call before forwarding and the `clientConnected` flag are gone. The release now happens after the request is forwarded instead of before; qrexec-client-vm writes the request, closes the pipe and exits, so nothing waits on it.
- Dropped: terminating `service_name` and `target_domain` (other request fields, only logged; tracker note `TRACKER-NOTE-request-fields.md`).
- New commit message (style-check 0 failures, 0 warnings).

## Owner note (C1.2)

1. Owner: `PipeClientThread()` in `qrexec-agent.c`, which reads each request from the `qrexec_trigger` pipe and holds the pipe client until it forwards the request; `SetRequestUser()` decides the handler account there, while the agent still holds the client.
2. Reused: `QpsGetClientToken()` (windows-utils#11), `QpsRead()`, `QpsDisconnectClient()`, `win_perror()`/`win_perror2()`, `LogInfo()`, `MAX_PATH_LONG_WSIZE`.
3. Sibling: qrexec-wrapper compares the user name with `GetUserName()` of the logged-on user's token (`CreatePipedProcessAsUser()` in windows-utils `exec.c`) and otherwise calls `LogonUser(name, ".", ...)`.
4. Places changed: `PipeClientThread()`, new `ReadClientString()` (replaces two copies of the same size-then-string read) and `SetRequestUser()`.

Duplication (C3.7), base -> head: the size-then-string read 2 -> 1 (`ReadClientString()`); `QpsDisconnectClient(` 1 -> 1 (moved into `cleanup`).

## Size (C3.1, C6.4)

`git diff --shortstat 02d51a15`: posted head 1 file, 134 insertions, 27 deletions; first revision of this lane (`eb976ca2`, hunk dropped) 131 and 28; this revision (`6bc95868`) 121 and 30. Above 30 changed lines because the fix needs the client's token, the two identity checks that keep it from being bypassed (identification-level tokens, an account named `(null)`), the name spelled as qrexec-wrapper compares it, string checks for the name it compares, and the release on the new refusal paths; 23 of the added lines are the Doxygen comments the file uses for its functions.

## Limits (for the facts)

- qrexec-wrapper selects the account by name, so a domain account whose short name equals the logged-on user's name isn't told apart. On `main` any local client picks any account.
- The identification-level refusal is checked by reading the code only.

## Records

- Plan and council: `PLAN.md`, `round-1-RESPONSES.md`; `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19/`.
- Provenance: `prov19/` (S7's 4 Dec patch, the Gemini review, the diff between them and the posted commit).
- Build and live run: `build19/`, `e2e19/`, proof folder `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/`.
