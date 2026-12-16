# FACTS: QubesOS/qubes-notification-proxy#24, revision of 16 Dec 2026

Kind: [bug:low] (no security claim). Title: "Return an error instead of exiting on UnknownError [bug:low]".
Reader: the package maintainer (Marek); keep it short, like the repository's own PR bodies (median 29 visible words, p90 65;
single-commit PRs reuse the commit message).

## Symptom

- `notification-proxy-client` (the `qubes-notification-agent` service in a qube) reaches `todo!()` when the notification server
  answers a call with `ReplyMessage::UnknownError`. The agent panics ("not yet implemented") and exits.
- The call that triggered it gets `org.freedesktop.DBus.Error.NoReply: Remote peer disconnected`. Every other notification still
  waiting for an answer is lost. A notification sent right after (0.5 s) fails with `NameHasNoOwner ... unit is invalid` and is
  not shown. systemd restarts the agent (NRestarts 0 -> 1), and later notifications work again.

## Who is affected, when

- Any qube whose applications send a notification that the server can't pass on. One trigger: a vendor category hint such as
  `x-gnome.music` (the `x-vendor.` form of the Desktop Notifications Specification). The server's category check accepts only
  `[a-z.]`, so it rejects it with `zbus::Error::MissingParameter("Invalid category")`, which the server sends back as
  `UnknownError`. The server also sends `UnknownError` for other `zbus` errors that are not D-Bus method errors.
- Reported as QubesOS/qubes-issues#11355 (opened by us). Qubes OS 4.3 ships agent 1.1.2, which has the same `todo!()`.

## Cause

`client_server()` in `src/bin/notification-proxy-client.rs` handles each `ReplyMessage`; the `UnknownError` arm was `todo!()`.

## The change

The `UnknownError` arm now does what the `DBusError` arm does: it takes the waiting call for that sequence number out of the
map and answers it with an error. It sends no name or message, so `Server::notify()` turns it into
`org.freedesktop.DBus.Error.Failed` with the message `failed`, as for any error without a message. Only that call fails; the
agent keeps running and other pending calls are unaffected. 8 lines added, 1 removed, one file.

## Why this design

- The reply loop owns the map of pending calls, and the arm next to it already answers a call with an error; no new helper.
- `UnknownError` carries only the sequence number, so the client doesn't know why the server failed; it doesn't make up a reason.
- Whether vendor categories should be accepted is a separate question; this PR only stops the crash.

## Verification

- Where: bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, KSM off in dom0), 16 Dec 2026. dom0 kept its stock
  `qubes-notification-daemon-1.1.2-1.fc41`. The commit was cherry-picked onto `v1.1.2-r4.3` (what 4.3 ships), built as the fc44
  RPM, and installed in a throwaway clone of the fedora-44-xfce template. Three agents in turn in one qube: the official agent
  (stock), the agent with this commit (patched), and the agent rebuilt from `v1.1.2-r4.3` without it (reverted).
- In each, three `gdbus` Notify calls: one with category `x-gnome.music`, a plain one 0.5 s later, a plain one a few seconds later.
- Results (from the run log, 16 Dec 02:59-03:01 UTC):

  | | stock agent 1.1.2 | with this change | reverted |
  |---|---|---|---|
  | 1st call (category rejected) | `NoReply: Remote peer disconnected`; agent panics, restarted | `org.freedesktop.DBus.Error.Failed: failed`; same PID, no restart | as stock |
  | 2nd call, 0.5 s later | `NameHasNoOwner ... unit is invalid`; not shown | returns ID 2; shown in dom0 | as stock |
  | 3rd call | shown | shown | shown |

- Decisive verbatim lines, patched arm:

  ```
  Error: GDBus.Error:org.freedesktop.DBus.Error.Failed: failed
  (uint32 2,)
  [patched] agent after: active 640 0
  ```

  Stock arm:

  ```
  Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
  thread 'main' (683) panicked at src/bin/notification-proxy-client.rs:356:63:
  not yet implemented
  Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
  ```

- Full-screen dom0 screenshots on the proof page show the second notification only with this change.
- `cargo test`: 8 passed on `main` and on the commit (fedora:41 container with qubes-utils-devel 4.3.17);
  `RUSTFLAGS="-D warnings" cargo build --release` passes on both.
- Not tested: the `main` head (1.2.0) as a package, because 4.3 ships 1.1.2 and the commit applies to it unchanged; notification
  actions and replies.
- Proof page (full log, screenshots, build record): PROOF_URL

## Limits

The caller sees the generic message `failed`; the server's log says what went wrong.

## References

Fixes QubesOS/qubes-issues#11355
