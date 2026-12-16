# QubesOS/qubes-desktop-linux-manager#366: notification escape added (decision)

marmarek, 16 Dec 19:59 UTC, answering our question whether #366 or a separate PR should escape the description in the devices widget's notifications: "It's okay to add it here". Earlier (18:21 UTC): "Escaping when displaying them is IMO the correct approach."

Decision: add two commits on top of the PR's signed head 810f446, a one-line fix and its test, and queue it as a pr-revision (a fast-forward push, no force-push of the reviewed commits) with a short comment to marmarek that depends on it.

- The owner of the state is `DevicesTray.emit_notification()` (`qui/devices/device_widget.py`), the one function that builds the body of every device notification. The fix escapes the message there with `GLib.markup_escape_text()`, the helper #366 already uses for the menu labels; no new helper. The seven callers pass plain text; the microphone notification builds its own body with a bold qube name and stays as it is.
- Rejected: escaping at the seven call sites, plus the exception text at two of them (nine places doing one job), and escaping in the device object (entities in every other use of the name, and against marmarek's "escaping when displaying").
- The test goes into the existing `qui/tests/test_device_widget.py` with its `tray` fixture and the file's own `mock.patch.object(Gio.Notification, ...)` pattern, asserting a literal escaped body. Three arms: fails on the PR head, passes on the branch, fails with the fix reverted.
- Code and commit messages written by Claude Fable 5.1 (this session's transcript). Plan round 1 (3 blocking points, accepted), patch round 2 (clean, 4 non-blocking accepted), shape round 3 (ship on tree 69378b22b2677a3d8e212208f8fa2f89110cbd95), critic GPT 6.3 Astra.
- shortstat vs main: PR head 2 files +34 -7; revision 4 files +51 -9 (the added commits: 2 files +17 -2, 2 of them production lines). The growth is the addition marmarek agreed to, not an answer to a size or duplication remark.
- Title unchanged: both places it now escapes are Pango markup, and the prose round's critic cut nothing from it.
- Live proof on bare-metal Qubes OS 4.3.2 (official 4.3.26, 4.3.26 plus the change, official again): proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r4/. The menu part keeps its earlier proofs (366-r2 live, 366-r3 CI); the menu commits are unchanged.
