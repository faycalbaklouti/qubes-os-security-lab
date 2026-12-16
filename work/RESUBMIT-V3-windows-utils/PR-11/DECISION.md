# QubesOS/qubes-windows-utils#11: decision (lane RESUBMIT-V3-windows-utils, 16 Dec 2026)

Decision: **keep the code, write a new commit message and a new body.** One commit. The shape round (round 2) cut two comments that promised more than the code keeps, so the tree is `be4cfa3e9de9c152a488d4cac3e42769c505ed0a`; it differs from the tested tree `c57ef1d9` (posted head `69793a08`) only in those two comments, so the compiled code is the same and the end-to-end record of 12 Dec applies; no new live run.

## State of the PR (snapshot 2026-12-16T01:58:57Z; PR updated 12 Dec 19:39 UTC)

- Head `69793a08`, one commit on `main` `4bc6bebc` (unchanged on upstream), +46 -0 in `include/pipe-server.h` and `src/pipe-server.c`. No review, no comment.
- Needed by our QubesOS/qubes-core-agent-windows#19, whose 16 Dec revision (lane RESUBMIT-V3-core-agent-windows) still calls `QpsGetClientToken()` the same way.
- Kind `[bug:low]` (unchanged): a local standard user in a Windows qube can pick the handler account; it stays inside the qube, outside the Qubes threat model.
- The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer and was made in a Gemini 4 Carbon session on 10 Dec; the body was written by Gemini 4 Carbon (RESUBMIT-ATTRIB). Both are replaced.

## Who wrote the posted code (checked 16 Dec)

- RESUBMIT-ATTRIB: lane S7 (Claude Opus 5.5, session `ses_dbedee76bffe1POZsCi9TRI45i`, 4 Dec 13:23 UTC) wrote 30 of the 31 distinct added lines.
- This lane compared S7's patch as published on 4 Dec (tracker `ba340c458`, `patches/verified/saturation/s7-windows-tools-pvdrivers/qubes-windows-utils.patch`, first commit) with the posted diff: the added lines in `pipe-server.h` and `pipe-server.c` are identical.
- The one line S7 did not write is the access mask of `OpenThreadToken()`: S7 had `TOKEN_QUERY`; the Gemini 4 Carbon review of the same day (`verification/verified-patches/saturation/reviews/14-gemini-review-s7-qwt-and-pvdrivers.md`, F1) proposed `TOKEN_QUERY | TOKEN_IMPERSONATE`, and S7's published patch took it over.
- This lane (Claude Opus 5.5) decided that line again from what the only caller needs: core-agent-windows#19 calls `ImpersonateLoggedOnUser()` on the token and `GetUserNameW()` under it (the way qrexec-wrapper reads the logged-on user's name), and `ImpersonateLoggedOnUser()` on an impersonation token needs `TOKEN_QUERY` and `TOKEN_IMPERSONATE`; `GetTokenInformation()` (impersonation level, user SID) needs `TOKEN_QUERY`. That is the minimum, and it is the text already on the branch, so the line stays as it is. The commit message now states the reason.

## Why keep (C1.2, C3.1, C3.7)

- Owner: `QpsReaderThread()` is the only code that reads from the client's pipe, so it is where the client's security context can be captured (impersonation uses the context of the last message read); the token is stored in the `PIPE_CLIENT` and closed in `QpsReleaseClient()`, where the client's other resources are freed. No second place captures or frees it.
- `QpsGetClientToken()` has the shape of `QpsGetClientData()` (get the client with a reference, lock, read the field, unlock, release). It hands out a duplicate so the caller's handle stays valid after the client disconnects and `QpsReleaseClient()` closes the original.
- `exit()` when `RevertToSelf()` fails: a reader thread that keeps running as the client must not go on; the file already exits on an allocation failure (`pipe-server.c:156`).
- Options rejected (PLAN.md): the client's process ID with `GetNamedPipeClientProcessId()` and `OpenProcessToken()` (qrexec-client-vm exits right after writing, and a PID can be reused); capturing on every read (one client per pipe instance, the first read already identifies it); `TOKEN_QUERY` only (the caller could not impersonate it to get the name the way qrexec-wrapper compares it).

## Size (C3.1)

45 non-test lines (`git diff --numstat`: 8 in the header, 37 in the source); posted 46. Above 30 because a new exported function needs its declaration and comment (9) and the accessor in the file's idiom (24), plus the capture (10), the field (1) and the release (2). Nothing can go without losing the refcounted, locked access or the handle's lifetime.

## style-check --kind shape (0 failures, 6 warnings)

- size 46: reason above.
- prod-copy header 177-180 / source 852-855: the declaration and the definition of the same function.
- prod-copy source 861-866 / 822, same-stmt `QpsGetClient(Server, ClientId)`, same-stmt `LeaveCriticalSection(&client->Lock)`: the file's per-client accessor idiom, written the same way in `QpsSetClientData()` and `QpsGetClientData()`; a shared helper for two or three accessors is new machinery (C3.2).

## Tests (C4.1, C4.7)

The repository has no unit tests and CI only builds it (GitLab `r4.3:build:vm-win10`), so there is no test commit to split. Verification is the EWDK build and the live run of 12 Dec on this same tree (tracker `proofs/QubesOS__qubes-windows-utils__11/`, lane L7b, Claude Opus 5.5).

## Records

- Plan: `PR-11/PLAN.md`; council `COUNCIL/RESUBMIT-V3-windows-utils-PR-11/` (round 1 plan, round 2 shape) and `COUNCIL/RESUBMIT-V3-windows-utils-PR-11-body/` (prose).
