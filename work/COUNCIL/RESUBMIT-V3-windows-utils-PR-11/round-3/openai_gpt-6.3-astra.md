BLOCKING: none

NON-BLOCKING:
- Smallest fix | Capture the pipe client's token in the reader and expose a caller-owned handle. The diff does only that; account selection remains in the agent.
- Ownership | `PIPE_CLIENT.Token` (`src/pipe-server.c:47`) holds the state. `QpsReaderThread()` captures it at lines 345–351, `QpsGetClientToken()` duplicates it at lines 866–872, and `QpsReleaseClient()` closes it at lines 265–266. No duplicate capture or cleanup.
- Existing helpers | I searched `src/pipe-server.c` and `include/pipe-server.h` for token access, impersonation, handle duplication and client accessors. The getter follows `QpsGetClientData()` at line 833, reusing `QpsGetClient()` and `QpsReleaseClient()`. No existing token accessor or test fixture.
- Deletions | None. The two token checks serve different purposes: deciding whether to capture and reporting an unavailable token. No tests were added or changed.
- Public behaviour | `include/pipe-server.h:174–180` exports the getter. Every pipe server now attempts impersonation until capture succeeds, even without a getter call. Failed capture still permits buffering; failed `RevertToSelf()` terminates the process (`src/pipe-server.c:349–350`). Keep that failure path. No existing operators or configuration defaults change.

CHOICE: n/a
VERDICT: ship
