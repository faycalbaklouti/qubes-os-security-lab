BLOCKING: none

NON-BLOCKING:
- Smallest fix | Complete the matching `UnknownError` request with an error instead of panicking. The diff does only that.
- State ownership | `ServerInner.map` holds pending requests (`src/bin/notification-proxy-client.rs:13-15`). `Server::notify()` registers them at lines 210-212. `client_server()` removes and completes them at lines 294-301, 302-313 and 334-341. Only the last arm changes. The arms are mutually exclusive, so each reply removes one entry.
- Reuse | Searched `src/` for reply variants, sequence removal, oneshot senders, error conversion and test fixtures. `Server::notify()` already converts a missing message to `Failed("failed")` at line 218. No shared completion helper exists. The repeated lookup follows the [existing reply arms](https://github.com/QubesOS/qubes-notification-proxy/blob/b8c3dd971f21/src/bin/notification-proxy-client.rs#L294-L313).
- Deletions and tests | Delete nothing. No tests were added or changed. The eight library tests do not exercise client reply handling; their reported pass does not establish the regression fix.
- Scope | Only the failed caller receives a D-Bus error; other pending requests remain in the map. No changes to operators, defaults, wire format, restart handling or existing tests.

CHOICE: n/a

VERDICT: ship
