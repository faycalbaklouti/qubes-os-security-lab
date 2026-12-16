BLOCKING:
- `src/bin/notification-proxy-client.rs:340-343` | Delete the invented error name and rejection message. `Server::notify()` at line 218 discards the name and already supplies `"failed"` when the message is absent. `src/bin/notification-proxy-server.rs:163-170` maps every non-method error to `UnknownError`, including failures propagated from the notification daemon call at `src/lib.rs:747-759`. The client cannot conclude that dom0 rejected the notification. | Keep `.send(Err((String::new(), None)))` and the existing per-request completion logic.

NON-BLOCKING:
- The smallest fix is to fail only the pending request identified by `sequence` and continue processing replies. The diff goes beyond that by inventing a cause. | Keep the single `UnknownError` arm with the reduced payload.
- `client_server()` owns pending reply dispatch through `ServerInner::map`. `Server::notify()` registers the sender at `src/bin/notification-proxy-client.rs:210-211`. The `Id`, `DBusError` and `UnknownError` arms remove and complete it at lines 294-301, 302-313 and 334-344 respectively. | Keep the existing dispatch pattern. The three arms handle distinct reply variants. Only `ServerRestart` drains all pending requests.
- Searched all seven Rust files for `UnknownError`, `DBusError`, `remove(&sequence)`, `send(Err`, `oneshot` and the D-Bus failure name. No shared completion helper or failure-name constant exists. | Reuse the error conversion at line 218. No helper extraction is needed.
- No other hunk, branch or test needs deletion. The library fixture at `src/lib.rs:767` does not exercise client reply dispatch. No guard-only test was added. | No operators, defaults, wire types or existing tests change. The supplied context reports eight passing library tests on both trees; I did not independently run them.

CHOICE: n/a
VERDICT: shrink
