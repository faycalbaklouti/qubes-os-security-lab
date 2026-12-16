# RESUBMIT-V3-windows-utils lane notes

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T02:34Z
guide read: qubes-windows-utils 2026-12-16T02:34Z (qubes-code-quality/references/repos/qubes-windows-utils.md)

## Lane host and model

- Runs on aws2. Writer model Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; `family.note`: Fable unavailable at 02:32:22Z, refusal fallback chain Claude only). No subagents; council.py and prose_writer.py only.

## Duplicate check (16 Dec 02:4x UTC)

- JUDGE-QUEUE items, claimed, done, held, held-archive, held-released, prejudge, verdicts: no record for QubesOS/qubes-windows-utils#11 (grep `windows-utils`; the only hits are other repositories).
- tracker docs/submissions.md: one row, PR #11 itself. No earlier rework lane for this PR.
- Open PR #9 in the repository is Person810's (`exec: compare user names case-insensitively`), on `src/exec.c`; it doesn't overlap this PR.

## PR #11

- Snapshot 2026-12-16T01:58:57Z: open, head `69793a08ec158e7c373b49ba8b100b642ecc6b97`, base `main` `4bc6bebc`, no review, no comment, mergeable.
- Owner note (C1.2): (1) Owner: `QpsReaderThread()` reads every byte a client sends and is the only place that can capture the client's security context; the token lives in the `PIPE_CLIENT` it belongs to and is freed in `QpsReleaseClient()`, the function that frees the rest of the client. (2) Reused: `QpsGetClient()`/`QpsReleaseClient()` refcounting, `client->Lock`, `win_perror()`, the accessor shape of `QpsGetClientData()`. (3) Siblings: `QpsSetClientData()`/`QpsGetClientData()` read per-client fields the same way; `exec.c` `GetLoggedOnUserToken()` impersonates and calls `RevertToSelf()`. (4) Places changed: `PIPE_CLIENT`, `QpsReleaseClient()`, `QpsReaderThread()`, new `QpsGetClientToken()` and its declaration.
- Duplication (C3.7), base -> head: `ImpersonateNamedPipeClient(` 0 -> 1, `CloseHandle(Client->Token)` 0 -> 1, `QpsGetClient(Server, ClientId)` 6 -> 7 (one per public accessor, the file's idiom).
- shortstat vs `4bc6bebc`: posted head 2 files, 46 insertions; this branch 2 files, 46 insertions (same tree `c57ef1d9c31cbc85ae688cee1e3a8ddffb67c989`).
- Commit `fe66cd9d371c38182be5b04880116b4e196868f6`, new message (no trailer). style-check commit-msg: 0 failures, WARN prefix (`pipe-server:` is used in this repository's recent history, guide section 5).
- style-check shape: 0 failures, 6 WARN, answered in PR-11/DECISION.md.
