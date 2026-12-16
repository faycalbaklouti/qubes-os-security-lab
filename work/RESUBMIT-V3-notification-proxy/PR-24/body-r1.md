When dom0's notification-proxy-server can't pass a notification on, it replies with UnknownError. One example is when it rejects the category hint `x-gnome.music`. notification-proxy-client reached todo!() there and exited. That dropped the notification and every other one still waiting for an answer. Notifications sent right after also failed until systemd restarted the agent.

Return a D-Bus error to the application instead, as the client already does for DBusError replies. UnknownError carries no reason, so the application gets `org.freedesktop.DBus.Error.Failed` with the message `failed`. The reason is in the server's log.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with the stock 1.1.2 daemon in dom0. The commit was cherry-picked onto v1.1.2-r4.3 and installed in a fedora-44-xfce qube. Before, a Notify call with category `x-gnome.music` got `NoReply` and the agent panicked and was restarted. A plain notification sent 0.5 s later failed with `NameHasNoOwner` and was not shown. After, that call gets `Failed: failed`, the agent keeps running with the same PID, and the next notification is shown in dom0. I didn't test the main head (1.2.0) as a package, or notification actions and replies. Full log and screenshots: PROOF_URL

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
