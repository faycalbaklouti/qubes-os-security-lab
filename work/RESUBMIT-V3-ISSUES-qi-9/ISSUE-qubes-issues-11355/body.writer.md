### Qubes OS release

R4.3.2, with qubes-notification-agent-1.1.2-1.fc44 in the qube and qubes-notification-daemon-1.1.2-1.fc41 in dom0.

### Brief summary

When dom0 refuses to show a notification from a qube, the notification agent in that qube panics and exits. The application gets a D-Bus `NoReply` error instead of an error answer. A notification sent right after that fails too, because the agent is gone until systemd restarts it.

Any qube with the notification agent hits this when dom0 rejects a notification. One trigger is a vendor category hint such as `x-gnome.music`, which is the `x-vendor.` form from the Desktop Notifications Specification. Dom0 rejects it.

### Steps to reproduce

In a qube based on fedora-44-xfce, run these as the user:

1. `gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000`
2. `gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000`
3. `journalctl --user -u qubes-notification-agent`

### Expected behavior

The first call gets a D-Bus error, the agent keeps running and the second notification is shown.

### Actual behavior

The first call gets `NoReply` and the agent panics with `not yet implemented`. The second call gets `NameHasNoOwner` and its notification is not shown.

### Additional information

- Cause: the reply for a rejected notification reaches a `todo!()` in the client: https://github.com/QubesOS/qubes-notification-proxy/blob/3000dbc0f3dfdf1b0540cc5b70c50d2f74538853/src/bin/notification-proxy-client.rs#L356
- Workaround: later notifications don't need one. The agent's unit restarts it after one second. In my test, a call 0.5 s after the panic failed and a call a few seconds later worked.
- Fix: QubesOS/qubes-notification-proxy#24. With it, the client returns a D-Bus error to the caller for this reply, as it already does for other error replies.
- Proof (bare-metal Qubes OS 4.3.2, with stock, patched and reverted agents): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-notification-proxy__24/README.md

<details><summary>Notification errors and agent restart</summary>

```
$ gdbus call ... Notify test 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
$ gdbus call ... Notify test 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000
Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
$ journalctl --user -u qubes-notification-agent
thread 'main' (683) panicked at src/bin/notification-proxy-client.rs:356:63:
not yet implemented
qubes-notification-agent.service: Scheduled restart job, restart counter is at 1.
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
