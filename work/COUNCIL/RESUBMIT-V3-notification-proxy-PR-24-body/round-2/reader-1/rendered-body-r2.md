The notification agent in a qube exits when the server returns an unknown error. The server rejects the category hint `x-gnome.music` because it allows only `[a-z.]`. It reports this as `UnknownError`, like any `zbus` error other than a D-Bus method error. The agent panics on `todo!()` when handling that reply. The caller gets `NoReply`, and new notifications can fail until systemd restarts the agent. Qubes OS 4.3 ships agent 1.1.2, which has the same `todo!()`.

On `UnknownError`, the agent now removes the matching pending call from the map, returns a D-Bus error to the caller and keeps running. The server logs the reason but omits it from the reply, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`.

Whether to accept vendor categories is a separate question.

[collapsed: Testing and verification]

[collapsed: Stock 1.1.2 (before)]

[collapsed: With this change (after)]

[collapsed: Normal use]

[collapsed: Repository tests]

Fixes QubesOS/qubes-issues#11355

Written with AI assistance: AI found the bug, wrote the patch and description, and ran the tests without manual verification.
