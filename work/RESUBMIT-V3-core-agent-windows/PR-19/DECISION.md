# QubesOS/qubes-core-agent-windows#19: decision (lane RESUBMIT-V3-core-agent-windows, 16 Dec 2026)

Decision: **rewrite the parts of the fix that a Gemini model wrote, drop one unrelated hunk and one check that guards nothing, rewrite the commit message.** One commit, `1ee326f75b4f6430b341985f4651fd5f5c9cffa9`, tree `3c528710029fb7912cd6d3142942172a5c5ce1ee`, written by Claude Opus 5.5 (this lane's writer while Fable access is constrained). New EWDK build and a new five-arm live run of exactly this tree.

## State of the PR (snapshot 2026-12-16T01:58:57Z; PR updated 12 Dec 19:39 UTC)

- Head `4a00bf6d`, one commit on `main` `02d51a15` (unchanged), +134 -27 in `src/qrexec-agent/qrexec-agent.c`. No review, no comment. Requires QubesOS/qubes-windows-utils#11 (ours, open, no review, head `69793a08`; its 16 Dec rework by lane RESUBMIT-V3-windows-utils keeps the code and changes two comments).
- Kind `[bug:low]`: a privilege escalation inside the Windows qube, outside the Qubes threat model.
- The posted commit subject is 74 characters (style-check FAIL above 60), the message has a `Co-authored-by: sisyphus-dev-ai` trailer and an "Also" paragraph.

## Who wrote the posted code (checked 16 Dec)

- RESUBMIT-ATTRIB: lane S7 (Claude Opus 5.5) wrote 57 of the 78 distinct added lines on 4 Dec; the commit was made on 10 Dec in a session that ran on Gemini 4 Carbon. The finding model isn't recorded.
- The tracker history (`prov19/` in this lane): the Gemini 4 Carbon review of 4 Dec carries a diff with code that S7's published version then took over (the `MAX_PATH` domain buffer, the `gotName` flag with its `LookupAccountSidW()` fallback, the `_wcsicmp()` comparisons and the `clientConnected` release). Under the 14 Dec rule that code gets an Opus rewrite before it goes out. `ReadClientString()` is in S7's own patch and stays.

## What this lane wrote (Claude Opus 5.5)

- `SetRequestUser()`: SYSTEM clients keep the requested account; for every other client the request's user name is replaced by the name `GetUserNameW()` returns under `ImpersonateLoggedOnUser()` of the client's token, which is how windows-utils `GetLoggedOnUserToken()` takes the logged-on user's name for qrexec-wrapper's comparison. A failed lookup refuses the request (no `LookupAccountSidW()` fallback). A client named `(null)` is refused, with `wcscmp()` as qrexec-wrapper compares that name.
- Removed on 16 Dec after a live test: the identification-level check. A standard user that holds SYSTEM's token at identification level can't write a request while impersonating it; Windows fails the write with error 1346 on every build (case I). The only identification-level token the agent can see is the client's own, which this commit passes on under the client's own name (case H). The check guarded nothing and its comment was wrong.
- Removed on 16 Dec (round 2, non-blocking): the case-insensitive comparison and its log line; the name is always replaced, and the request line the agent logs right after shows it.
- `PipeClientThread()`: the client is released once, in `cleanup`, which every path reaches; the call before forwarding and the `clientConnected` flag are gone. The live run shows it: case I's client is freed only with this commit.
- Doxygen narrowed (round 2, blocking 1): `SetRequestUser()` replaces the user name; `ReadClientString()`'s output contract.
- Dropped: terminating `service_name` and `target_domain` (other request fields, only logged; tracker note `TRACKER-NOTE-request-fields.md`).
- New commit message (style-check 0 failures, 0 warnings).

## Owner note (C1.2)

1. Owner: `PipeClientThread()` in `qrexec-agent.c`, which reads each request from the `qrexec_trigger` pipe and holds the pipe client until it forwards the request; `SetRequestUser()` decides the handler account there, while the client's token is available.
2. Reused: `QpsGetClientToken()` (windows-utils#11), `QpsRead()`, `QpsDisconnectClient()`, `win_perror()`/`win_perror2()`, `MAX_PATH_LONG_WSIZE`.
3. Sibling: qrexec-wrapper compares the user name with `GetUserName()` of the logged-on user's token (`CreatePipedProcessAsUser()` in windows-utils `exec.c`) and otherwise calls `LogonUser(name, ".", ...)`.
4. Places changed: `PipeClientThread()`, new `ReadClientString()` (replaces two copies of the same size-then-string read) and `SetRequestUser()`.

Duplication (C3.7), base -> head: the size-then-string read 2 -> 1 (`ReadClientString()`); `QpsDisconnectClient(` 1 -> 1 (moved into `cleanup`); user-name decisions 0 -> 1 (`SetRequestUser()`, one call).

## Size (C3.1, C6.4)

`git diff --shortstat 02d51a15`: posted head 134 insertions, 27 deletions; first revision of this lane (`eb976ca2`) 131 and 28; tree `6bc95868` 121 and 30; this tree (`3c528710`) 105 and 30. `style-check --kind shape`: 0 failures, 1 warning (size, 135 changed lines). Above 30 because the fix needs the client's token and its SYSTEM check, the name taken as qrexec-wrapper compares it, the `(null)` refusal, the string checks that replace two copies of the read, the release on the refusal paths, and the Doxygen comments the file uses for its functions (20 of the added lines).

## Must keep working (C1.5)

The callers of qrexec-client-vm in Qubes Windows Tools: advertise-tools at boot (SYSTEM, asks for `(null)`: unchanged, checked in every arm), the Send To shortcuts (the logged-on user asks for `%USERNAME%`: case A), `update-time.bat` (run from a SYSTEM service: unchanged). Normal use in every arm: `qubes.VMShell`, the boot-time call, both services, a Notepad window from dom0.

## Limits (for the facts)

- qrexec-wrapper selects the account by name, so a domain account whose short name equals the logged-on user's name gets the logged-on user's account. On `main` any local client picks any account.
- Not tested: a logged-on standard user, a domain account, UAC on, Windows 10 or Server, a full installer built from these branches.

## Records

- Plan and council: `PLAN.md`; `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19/` round 1 (plan), round 2 (patch, two blocking points answered in its RESPONSES.md), round 3 (shape on tree `3c528710`, GPT 6.3 Astra, `ship`, RESULT clean, `TREE`).
- Body: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19-body/`.
- Provenance: `prov19/`. Build: `build19/` (run-build3). Live run: `proof-for-publish/QubesOS__qubes-core-agent-windows__19-rev/`.
- Noticed, not part of this PR: `update-time.bat` passes three `|`-separated arguments where qrexec-client-vm reads four, so it may print usage instead of calling `qubes.GetDate` (read from the code only, not tested; tracker material at most).
