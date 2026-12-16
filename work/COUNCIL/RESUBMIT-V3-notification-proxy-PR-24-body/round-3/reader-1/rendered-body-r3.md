The notification agent in a qube exits when the server returns an unknown error. The server allows only `[a-z.]` in category hints, so it rejects `x-gnome.music`. It reports this as `UnknownError`, like any `zbus` error other than a D-Bus method error. That reply triggers a panic in `todo!()`. The caller gets `NoReply`, and new notifications can fail until systemd restarts the agent. Qubes OS 4.3 ships agent 1.1.2, which has the same `todo!()`.

On `UnknownError`, the agent now removes the matching call from the map, replies with a D-Bus error and keeps running. The server logs the reason but doesn't send it, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`.

Vendor category support is a separate question.

[collapsed: Testing and verification]

[collapsed: Stock 1.1.2 (before)]

[collapsed: With this change (after)]

[collapsed: Normal use]

[collapsed: Repository tests]

Fixes QubesOS/qubes-issues#11355

Written with AI assistance: AI found the bug, wrote the patch and description, and ran the tests without manual verification.
