# FACTS: QubesOS/qubes-notification-proxy#24, revision of 16 Dec 2026

Kind: [bug:low] (no security claim). Title: "Return an error instead of exiting on UnknownError [bug:low]".
Reader: the package maintainer (Marek). Keep the visible text short, like the repository's own PR bodies (plain paragraphs, an
issue line; PR #22). The structure below was decided in the plan council (PLAN.md) and is required.

## Symptom (visible text, first)

- The notification agent in a qube exits when the server returns an unknown error. One trigger is the category hint
  `x-gnome.music` (the `x-vendor.` form of the Desktop Notifications Specification): the server's category check accepts only
  `[a-z.]`, so it rejects it, and the server reports that, like any `zbus` error that is not a D-Bus method error, as
  `ReplyMessage::UnknownError`.
- The client's arm for that reply was `todo!()`, so the agent panics ("not yet implemented"). The caller gets `NoReply`. Other
  pending calls can lose their replies (inferred from the exit, not tested). New notifications can fail until systemd restarts
  the agent: in the test, one sent 0.5 s later failed with `NameHasNoOwner` and was not shown.
- Reported as QubesOS/qubes-issues#11355. Qubes OS 4.3 ships agent 1.1.2, which has the same `todo!()`.

## The change (visible text, second)

- Return a D-Bus error to the caller and keep the agent running: the `UnknownError` arm in `client_server()`
  (`src/bin/notification-proxy-client.rs`) takes the waiting call for that sequence number out of the map and answers it with
  an error, as the `Id` and `DBusError` arms do for their replies.
- The server gives no reason, so the agent returns a generic D-Bus error: `org.freedesktop.DBus.Error.Failed: failed`, through
  the existing conversion in `Server::notify()`. The server's log has the reason.
- Whether vendor categories should be accepted is a separate question; this PR only stops the crash. One file, 8 lines added,
  1 removed.

## Testing and verification (bold spoiler: three to five sentences, the proof link, two screenshots)

- Bare-metal Qubes OS 4.3.2, KSM off in dom0, dom0 kept its stock `qubes-notification-daemon-1.1.2-1.fc41`. The commit was
  cherry-picked onto `v1.1.2-r4.3` (what 4.3 ships), built as the fc44 RPM and installed in a throwaway fedora-44-xfce qube.
  Three agents in turn: stock 1.1.2, with this change, and rebuilt without it (reverted, same result as stock).
- Each arm: Notify with category `x-gnome.music`, a plain Notify 0.5 s later, a plain Notify a few seconds later.
- Before: NoReply, panic, restart, and the 0.5 s call fails and is not shown. After: `Failed: failed`, same PID, no restart, and
  both later calls are shown.
- Source check of `main` (1.2.0, `b8c3dd971f21`) and the commit: the real client under `dbus-run-session` with a stand-in server
  that answers `UnknownError`. `main` panics and exits; with the commit the call gets `Failed: failed` and the next call
  returns an ID.
- Not tested: 1.2.0 as an installed package; several notifications pending at once; notification actions and replies.
- Proof page (full logs, all six screenshots, the source check, build record): PROOF_URL
- Screenshots to embed in the spoiler (full dom0 screen 2 s after the 0.5 s call; captions as given):
  - Stock 1.1.2: no "test 2" pop-up.
    `![Stock 1.1.2: no pop-up for the second notification](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2bbaf7abf506be5cb5f281c78c035cf53bf22b2d/proofs/QubesOS__qubes-notification-proxy__24/revision-2026-12-16/screenshots/stock-fullscreen.png)`
  - With this change: the "test 2 (patched)" pop-up is shown.
    `![With this change: the second notification is shown](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2bbaf7abf506be5cb5f281c78c035cf53bf22b2d/proofs/QubesOS__qubes-notification-proxy__24/revision-2026-12-16/screenshots/patched-fullscreen.png)`

## Decisive lines (four plain folds below the spoiler, verbatim, nothing else)

Commands, in the qube (`$N` is `gdbus call --session --dest org.freedesktop.Notifications --object-path
/org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify`; agent state is
`systemctl --user show -p MainPID,NRestarts --value qubes-notification-agent`):

```
$N e2e 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
$N e2e 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000      # 0.5 s later
$N e2e 0 '' 'test 3' 'normal notification' '[]' '{}' 8000                 # a few seconds later
```

Fold 1, stock 1.1.2 (before):

```
[stock] agent before the test: active 675 0
Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
thread 'main' (683) panicked at src/bin/notification-proxy-client.rs:356:63:
not yet implemented
Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
[stock] agent after: active 943 1
```

Fold 2, with this change (after):

```
[patched] agent before the test: active 640 0
Error: GDBus.Error:org.freedesktop.DBus.Error.Failed: failed
(uint32 2,)
[patched] agent after: active 640 0
```

Fold 3, normal use (third call, a few seconds later): stock `(uint32 2,)`, with this change `(uint32 3,)`, reverted
`(uint32 2,)`; shown in dom0 in every arm.

Fold 4, the repository's tests (`cargo test` in a fedora:41 container, qubes-utils-devel 4.3.17), on `main` and on the commit:

```
test result: ok. 8 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.01s
```

They cover the library (serialization and validation), not the client's reply loop.

## End of the body

`Fixes QubesOS/qubes-issues#11355`, then the disclosure sentence, which the lane adds (not the writer).
