BLOCKING: none

NON-BLOCKING:
- Only SYSTEM may choose the handler account; every other client must use its token’s user name, with `(null)` refused. | The diff also validates both incoming strings and releases the pipe client on failure. Keep both changes: the agent consumes those strings before dispatch, and the new refusal paths need cleanup.
- `src/qrexec-agent/qrexec-agent.c:1308` owns the request. `SetRequestUser()` at lines 1245–1302 makes the account decision once, called at line 1342. `ReadClientString()` at lines 1215–1234 checks both fields through calls at lines 1328 and 1335. Line 1371 releases the client once. | No duplicate decision, filter or scheduling logic to remove.
- I searched the agent, wrapper, client and Windows utilities for token access, user-name lookup, string readers, size constants and test fixtures. | Keep `QpsGetClientToken()`, `QpsRead()`, `MAX_PATH_LONG_WSIZE` and `QpsDisconnectClient()`. `GetLoggedOnUserToken()` in `windows-utils/src/exec.c:34` identifies the console user, not the pipe client. `src/qrexec-wrapper/qrexec-wrapper.c:904` confirms why the exact `(null)` comparison must stay.
- No test files changed. The supplied live cases exercise account selection and refusal. Case I fails in Windows before the agent receives a request. | Count case I as evidence for removing the former impersonation-level guard, not as a passing test of the patched agent. No guard-only test remains in the diff.
- Lines 1222–1231 newly reject undersized, oversized, odd-length or unterminated strings. Line 1282 terminates the agent if reverting impersonation fails. The successful disconnect moves after dispatch. | Keep those paths. No existing comparison operator, policy default or test changes. The documented short-name collision between domain and logged-on accounts remains a limitation.

CHOICE: n/a

VERDICT: ship
