# Responses, shape round 1 (critic GPT 6.3 Astra, verdict shrink); author Claude Opus 5.5

Tree reviewed: b6d90005375557f975ec68f7e495a270cf9587dc (byte-identical to PR head ba5b801d).
`git diff --shortstat origin/main`: before 1 file changed, 11 insertions(+), 1 deletion(-); after 1 file changed, 8 insertions(+), 1 deletion(-).

## BLOCKING

1. Invented error name and rejection message (`notification-proxy-client.rs:340-343`). Accepted: fixed in the owner, no new branch.
   Checked: `Server::notify()` maps every `Err((_a, b))` to `zbus::fdo::Error::Failed(b.unwrap_or("failed"))` (line 218), so the
   name string was never used. The server sends `UnknownError` for every `zbus` error that is not a D-Bus method error
   (`notification-proxy-server.rs:163-171`), which includes failures of the call to the real notification daemon
   (`src/lib.rs:747-759`), so "rejected by dom0" claimed a cause the client cannot know. The arm now sends
   `Err((String::new(), None))`; the caller gets `org.freedesktop.DBus.Error.Failed` with the message `failed`, through the same
   conversion as every other error reply. This changes the tree, so the end-to-end run is repeated on the new tree.

## NON-BLOCKING

1. Smallest fix is to fail only the request named by `sequence` and keep going. Accepted: that is what the arm does, now without
   the made-up cause.
2. Owner is `client_server()` with `ServerInner::map`; three arms, distinct variants. Agreed, no change.
3. No shared completion helper or failure-name constant exists; reuse the conversion at line 218. Agreed: the new payload relies
   on that conversion.
4. No other hunk or test to delete; the lib fixture does not exercise client dispatch. Agreed. Tests were run in this lane
   (fedora:41 container, cargo 1.91.1, qubes-utils-devel 4.3.17): `cargo test` 8 passed on main and on the branch.
