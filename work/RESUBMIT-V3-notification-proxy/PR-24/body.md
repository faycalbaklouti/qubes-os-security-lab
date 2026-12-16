The server in dom0 replies with `UnknownError` when it can't forward a notification, for example when it rejects the category hint `x-gnome.music`. The agent hit `todo!()` and exited, dropping all pending notifications. New notifications also failed until systemd restarted the agent.

Return a D-Bus error to the application as for `DBusError`. `UnknownError` carries no reason, so the application gets `org.freedesktop.DBus.Error.Failed: failed`. The server logs the reason.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the stock 1.1.2 daemon in dom0. The commit was cherry-picked onto v1.1.2-r4.3 and installed in a fedora-44-xfce qube. Before, `x-gnome.music` triggered `NoReply`, an agent panic and a restart. A plain notification sent 0.5 s later failed with `NameHasNoOwner` and was not shown. After, the call returned `Failed: failed`, the agent kept its PID and dom0 showed the next notification. I didn't test the main head (1.2.0) as a package, several notifications pending at once, or notification actions and replies. Full log and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/417546a1f6055909646bfe9f7b3b8125e1709801/proofs/QubesOS__qubes-notification-proxy__24/README.md

</details>

<details><summary>Decisive lines</summary>

With this change:

```
Error: GDBus.Error:org.freedesktop.DBus.Error.Failed: failed
(uint32 2,)
[patched] agent after: active 640 0
```

Stock 1.1.2:

```
Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
thread 'main' (683) panicked at src/bin/notification-proxy-client.rs:356:63:
not yet implemented
Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
```

</details>

Fixes QubesOS/qubes-issues#11355

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in containers, with nothing checked by hand.
