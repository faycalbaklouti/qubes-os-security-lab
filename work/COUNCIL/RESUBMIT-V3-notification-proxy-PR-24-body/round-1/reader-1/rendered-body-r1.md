The server in dom0 replies with `UnknownError` when it can't forward a notification, for example when it rejects the category hint `x-gnome.music`. The agent hit `todo!()` and exited, dropping all pending notifications. New notifications also failed until systemd restarted the agent.

Return a D-Bus error to the application as for `DBusError`. `UnknownError` carries no reason, so the application gets `org.freedesktop.DBus.Error.Failed: failed`. The server logs the reason.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11355

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in containers, with nothing checked by hand.
