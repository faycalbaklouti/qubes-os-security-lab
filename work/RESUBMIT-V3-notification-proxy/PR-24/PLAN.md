# PLAN: QubesOS/qubes-notification-proxy#24 revision (author Claude Opus 5.5)

Order, stated plainly: the revised code (tree 259f669e) had two shape rounds on 16 Dec before this plan existed; the pre-judge
held the item for that. This plan is critiqued now. If it picks option B (the current tree), the code gets one more removal-only
shape round on that exact tree after this decision (code council round 3), and only that tree is queued. Any other option means
new code, new patch and shape rounds and a new end-to-end run.

## Problem

The notification agent in a qube exits when the server returns an unknown error (qubes-issues#11355, `P: minor`,
`affects-4.3`; no maintainer comment yet). The caller gets `NoReply`, other pending calls lose their replies, and notifications
can fail until systemd restarts the agent. Cause: the `ReplyMessage::UnknownError` arm in `client_server()` is `todo!()`.

## Options for the code

A. Keep the PR head (`ba5b801d`): the arm sends `("org.freedesktop.DBus.Error.Failed", Some("Notification rejected by dom0"))`.
   Against: `Server::notify()` drops the name (client :218 on `main`), and the server sends `UnknownError` for every `zbus`
   error that is not a method error (server :163-171), including failures of the call to the real daemon, so "rejected by dom0"
   can be false.
B. Answer only the call named by `sequence` the way the `DBusError` arm does, with no made-up text:
   `.map.remove(&sequence).expect(..).send(Err((String::new(), None))).expect(..)`. The caller gets `Failed: failed` through the
   existing conversion. For: same owner, same idiom as its sibling arms, no guessed cause. Against: a generic message; the
   server's log has the reason. (Current tree 259f669e.)
C. Make the server send `DBusError` instead of `UnknownError`. Against: changes the trusted side, sends GUI-domain error text
   into the qube, and an unpatched client can still panic when an older server sends `UnknownError`.
D. Accept `x-vendor.` categories in the server's check. Against: removes one trigger, not the crash; a validation-policy change
   for the maintainers to decide, kept out of this PR.
E. Fold the "remove sender and answer" arms into a helper. Duplication count: 2 such arms on base, 3 with B. Against: it changes
   reply paths that work, which the bug doesn't need (C1.4, C2.1, C3.7); B follows the existing arms instead.

## Tests

The repository's tests are `#[cfg(test)] mod tests` in `src/lib.rs` (serialization and server-side validation). The client binary
has no test module or fixture, and a harness around the qrexec stdin/stdout loop would outweigh a one-arm fix; this repository's
contributors show a real D-Bus call instead (#15, #17). So no test commit: one commit, as the repository's single-commit PRs.
- `cargo test` and `RUSTFLAGS="-D warnings" cargo build --release` on `main` (the PR base, 1.2.0) and on the commit.
- Behaviour on `main` and the commit as source (done 16 Dec, `main-repro/` on the proof page): the real client built from
  each runs under `dbus-run-session`, a stand-in server answers the first Notify with `UnknownError` and the next with an ID.
  `main`: `NoReply`, panic at :334 `not yet implemented`, client exits, next call `ServiceUnknown`. Commit: `Failed: failed`,
  same PID running, next call `(uint32 102,)`.
- End to end on bare-metal Qubes OS 4.3.2 (KSM off, dom0 stock `qubes-notification-daemon-1.1.2-1.fc41`): the commit
  cherry-picked onto `v1.1.2-r4.3` (what 4.3 ships), built as the fc44 RPM. Three arms in one throwaway qube, each named by
  package and client sha256: stock `1.1.2-1.fc44`, patched `1.1.2-1.n24r.fc44`, reverted `1.1.2-1.l1notifstock.fc44`.
- Each arm: Notify with category `x-gnome.music`, a plain Notify 0.5 s later, a plain Notify a few seconds later (normal use).
- Assertions: stock and reverted give `NoReply`, the panic in the journal and NRestarts 0 -> 1, and the 0.5 s call fails with
  `NameHasNoOwner`. Patched gives `Failed: failed` with the same agent PID and NRestarts 0, and both later calls return IDs and
  show in dom0 (the 0.5 s failure is an observation, not a fixed restart interval). Full-screen dom0 screenshots 2 s after
  the second call and after the third call in each arm; all on the proof page, with KSM state and package versions.
- Not tested, and said so: 1.2.0 as a package, several notifications pending at once, notification actions and replies.

## Text

Body, in the repository's style (PR #22: reason in plain sentences, then the issue line):
1. Visible: "The notification agent in a qube exits when the server returns an unknown error", `x-gnome.music` as one trigger,
   what callers lose (other pending calls can lose their replies; new notifications can fail until systemd restarts the
   agent), then the change (return a D-Bus error to the caller and keep the agent running; the server gives no reason, so
   the agent returns a generic D-Bus error).
   No headings or tables.
2. `<details><summary><strong>Testing and verification</strong></summary>`: three to five sentences (where it ran, before and
   after, the source check on `main`, what was not tested), the proof link, and the stock and patched full-screen captures
   taken 2 s after call 2 (tracker commit 2bbaf7ab), each with a one-line caption.
3. Below it, four plain folds with decisive lines only, each led by its command: stock 1.1.2 (NoReply, panic, next call
   NameHasNoOwner, PID and NRestarts before and after), with this change (Failed: failed, next call ID, PID and NRestarts
   unchanged), normal use (the third call returns an ID in every arm), and `cargo test` (8 passed on `main` and on the commit).
   Full logs, the reverted arm and the `main` source check are on the proof page (user, 15 Dec: "Decisive lines only").
4. `Fixes QubesOS/qubes-issues#11355`, then one sentence `Written with AI assistance: AI found the bug, wrote the patch and
   description, and ran the tests without manual verification.` Environments stay in the fold; the per-step model list
   is on the proof page.
5. Order: after the final shape round on the exact tree, prose_writer.py writes the body again from the updated FACTS.md and
   the final diff, then one cut-only prose round; the proof page's model record is updated with that round.
Title: the commit subject without a component prefix, plus `[bug:low]` (all 9 single-commit PR titles equal the subject).

## Maintainers' preference, with evidence

- B matches their own code: the `Id` and `DBusError` arms (`be249891`, Demi, 2024) remove the sender for one sequence and
  answer it; B does the same. `ServerRestart` (same commit) drains the whole map and is precedent only for the generic
  error: it sends `Err(("Server died".to_string(), None))` (client :329 on `main`), which reaches callers as
  `Failed: failed` through :218, so a generic `failed` is already their behaviour.
- B uses the existing error conversion without guessing why the notification failed; no new dependency or protocol change.

## Decision

Option B, one commit, no test commit, text as above. Kind `pr-revision`. Then code council round 3 (`--kind shape`) on tree
259f669e, then the body written again (Text, step 5).
