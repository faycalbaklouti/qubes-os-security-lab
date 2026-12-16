# Round 2 (shape) responses (author Claude Opus 5.5)

Tree reviewed: c57ef1d9c31cbc85ae688cee1e3a8ddffb67c989. Verdict: shrink, one point.

## Blocking

1. The comments in `include/pipe-server.h` and on `PIPE_CLIENT.Token` promise a first-read capture and a token for "the data returned by QpsRead()"; if the first `ImpersonateNamedPipeClient()` fails, a later read captures it, so the promise can't be kept. Accepted, removal only: the header comment is now `// Get the access token of the client. Caller must CloseHandle() it.`, the field comment `// client's token, captured from ReadPipe`. The commit message no longer says "first". Fixed in the owner (comments), no new branch. New tree be4cfa3e9de9c152a488d4cac3e42769c505ed0a; the difference from the tested tree is these two comments only (`git diff c57ef1d9 be4cfa3e`).

## Non-blocking

- Keep the implementation; owner and helpers as stated: no change.
- "returns a copy of that token" (commit message): accepted, now "returns a new handle to that token".
- Every pipe server now tries impersonation; fatal `RevertToSelf()` branch kept: no change.

shortstat vs 4bc6bebc: before this round 2 files, 46 insertions; after 2 files, 45 insertions.
