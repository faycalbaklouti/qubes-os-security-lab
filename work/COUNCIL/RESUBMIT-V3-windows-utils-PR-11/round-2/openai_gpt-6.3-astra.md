BLOCKING:
- `include/pipe-server.h:174-175`, `src/pipe-server.c:47`, `commit-msg.txt:7-9` | The first read can queue data without a token. Lines 345-353 retry capture on subsequent reads, and Windows uses the security context of the last message read. The accessor cannot guarantee which buffered data that token identifies. ([learn.microsoft.com](https://learn.microsoft.com/en-us/windows/desktop/api/namedpipeapi/nf-namedpipeapi-impersonatenamedpipeclient?utm_source=openai)) | Remove the first-read and per-read identity guarantees. Keep the contract that the caller receives a handle to the client's cached token and must close it.

NON-BLOCKING:
- The smallest library change is to capture the inbound client's token in the reader and expose a separately owned handle to the server. The executable diff does only that. | Keep the implementation.
- `PIPE_CLIENT` owns the handle at `src/pipe-server.c:47`. `QpsReaderThread()` captures it at 345-351, `QpsGetClientToken()` checks and duplicates it at 852-874, and `QpsReleaseClient()` closes it at 265-266. | No duplicate capture, filtering, scheduling or cleanup to remove.
- Searched the supplied source and header for token capture, impersonation, handle duplication and client accessors. `QpsGetClient()` at 236 and `QpsReleaseClient()` at 246 already manage references. `QpsGetClientData()` at 833-850 supplies the locking pattern. | Keep those helpers. The existing user-data accessor cannot transfer handle ownership.
- The companion caller needs both requested token rights. `DuplicateHandle()` returns another handle to the same token object, not a separate token object. ([learn.microsoft.com](https://learn.microsoft.com/en-us/windows/win32/api/securitybaseapi/nf-securitybaseapi-impersonateloggedonuser?utm_source=openai)) | Keep both rights. Remove the claim that the token itself is copied from `commit-msg.txt:8-9`.
- Every pipe server now attempts impersonation, even without calling the new export. Failure to revert terminates the process at `src/pipe-server.c:349-350`, as Microsoft recommends. ([learn.microsoft.com](https://learn.microsoft.com/en-us/windows/win32/api/securitybaseapi/nf-securitybaseapi-reverttoself)) | Keep the fatal branch. No existing operators, defaults or tests change. The repository has no unit-test fixtures, and the diff adds no guard-only tests.

CHOICE: n/a

VERDICT: shrink
