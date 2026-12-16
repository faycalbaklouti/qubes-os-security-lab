The notification agent in a qube exits when the server returns an unknown error. One trigger is the category hint `x-gnome.music`: the server accepts only `[a-z.]` in a category, so it rejects it, and it reports that as `UnknownError`, like any `zbus` error that is not a D-Bus method error. The client's arm for that reply is `todo!()`, so the agent panics. The caller gets `NoReply`, and new notifications fail until systemd restarts the agent: in my test, one sent 0.5 s later failed with `NameHasNoOwner` and was not shown. Qubes OS 4.3 ships agent 1.1.2, which has the same `todo!()`.

This change returns a D-Bus error to the caller and keeps the agent running. The `UnknownError` arm in `client_server()` takes the waiting call for that sequence number out of the map and answers it with an error, as the `Id` and `DBusError` arms do. The server gives no reason, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`; the server's log has the reason.

Whether vendor categories should be accepted is a separate question; this PR only stops the crash.

<details><summary><strong>Testing and verification</strong></summary>

I ran it on bare-metal Qubes OS 4.3.2 with the stock dom0 daemon: the commit cherry-picked onto `v1.1.2-r4.3`, built as the fc44 RPM and installed in a throwaway fedora-44-xfce qube, next to the stock 1.1.2 agent and a rebuild without the change. Each agent got a Notify with category `x-gnome.music`, a plain Notify 0.5 s later and a plain Notify a few seconds later. Stock: `NoReply`, panic, restart, and the 0.5 s call fails and is not shown; with this change: `Failed: failed`, same PID, no restart, and both later calls are shown. A source check of `main` (1.2.0) under `dbus-run-session` with a stand-in server that answers `UnknownError` panics the same way, and with the commit the call gets `Failed: failed` and the next one returns an ID. I did not test 1.2.0 as an installed package, several notifications pending at once, or notification actions and replies.

Full logs, all six screenshots, the source check and the build record: PROOF_URL

Stock 1.1.2: no "test 2" pop-up.

![Stock 1.1.2: no pop-up for the second notification](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2bbaf7abf506be5cb5f281c78c035cf53bf22b2d/proofs/QubesOS__qubes-notification-proxy__24/revision-2026-12-16/screenshots/stock-fullscreen.png)

With this change: the "test 2 (patched)" pop-up is shown.

![With this change: the second notification is shown](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2bbaf7abf506be5cb5f281c78c035cf53bf22b2d/proofs/QubesOS__qubes-notification-proxy__24/revision-2026-12-16/screenshots/patched-fullscreen.png)

</details>

<details><summary>Stock 1.1.2 (before)</summary>

In the qube, `$N` is `gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify`; agent state is `systemctl --user show -p MainPID,NRestarts --value qubes-notification-agent`.

```
$N e2e 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
$N e2e 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000      # 0.5 s later
$N e2e 0 '' 'test 3' 'normal notification' '[]' '{}' 8000                 # a few seconds later
```

```
[stock] agent before the test: active 675 0
Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
thread 'main' (683) panicked at src/bin/notification-proxy-client.rs:356:63:
not yet implemented
Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
[stock] agent after: active 943 1
```

</details>

<details><summary>With this change (after)</summary>

Same commands.

```
[patched] agent before the test: active 640 0
Error: GDBus.Error:org.freedesktop.DBus.Error.Failed: failed
(uint32 2,)
[patched] agent after: active 640 0
```

</details>

<details><summary>Normal use</summary>

Third call, a few seconds later: stock `(uint32 2,)`, with this change `(uint32 3,)`, reverted `(uint32 2,)`; shown in dom0 in every arm.

</details>

<details><summary>Repository tests</summary>

`cargo test` in a fedora:41 container (qubes-utils-devel 4.3.17), on `main` and on the commit:

```
test result: ok. 8 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
```

They cover the library (serialization and validation), not the client's reply loop.

</details>

Fixes QubesOS/qubes-issues#11355

Written with AI assistance: AI found the bug, wrote the patch and description, and ran the tests without manual verification.
