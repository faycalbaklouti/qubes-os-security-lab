BLOCKING: none

NON-BLOCKING:
- Smallest fix | Complete only the pending request identified by `UnknownError.sequence` with an error and keep the client running. The diff does only that.
- State ownership | `ServerInner.map` holds pending requests (`src/bin/notification-proxy-client.rs:15`). `Server::notify()` registers them at line 211. `client_server()` removes and answers them at lines 294–301, 302–313 and 334–341. Only the last arm is new.
- Reuse | Searched all ten Rust files for `ServerInner`, `oneshot`, reply handlers, sequence lookups and error conversion. No shared reply helper exists. Keep the existing conversion at line 218: it ignores the error name and maps `None` to `Failed("failed")`.
- Deletions and tests | Delete nothing. The patch adds no tests or guards. The existing `src/lib.rs:767` test module covers validation, not client reply dispatch. The reported eight passing tests do not exercise this fix.
- Scope | No changes to operators, defaults, wire format or existing tests. Only the affected caller receives a D-Bus error instead of losing the client and all pending requests.

CHOICE: n/a

VERDICT: ship
