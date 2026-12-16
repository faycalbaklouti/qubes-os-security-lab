# PR 366, notification bodies: plan

Item RESUBMIT-V3-desktop-linux-manager-366-notify, QubesOS/qubes-desktop-linux-manager#366. Plan, code and commit messages by Claude Fable 5.1 (this session's transcript: every assistant message from 20:03 to 21:26 UTC is `claude-fable-5-1`). The notification sinks were found by this lane's 18:25 UTC session (Claude Opus 5.5) in FACTS-366.md. marmarek, 16 Dec 19:59 UTC, on the question whether #366 or a separate PR should escape the description in the devices widget's notifications: "It's okay to add it here". Earlier in the thread (18:21 UTC): "Escaping when displaying them is IMO the correct approach."

## Problem
The devices widget's notifications ("Device X is available.", "Attaching X to Y", "Device X has been removed." and four more) put the device description, which the qube that provides the device sets, into the notification body as is. dom0's notification daemon (xfce4-notifyd 0.9.6) advertises `body-markup` and renders `<b>`, `<i>`, `<u>` and `<a href>` in that body, so a USB device named `<b><u>FAKE DOM0</u></b>` shows bold underlined text in a dom0 notification, and the tags disappear. The PR's two pushed commits (3e6e054, 810f446, signed, PR head since 19:01 UTC) cover the menu labels only.

## Owner note (C1.2)
1. Owner: `DevicesTray.emit_notification()` in `qui/devices/device_widget.py` (lines 860-870 on the PR head). It is the one function that builds a device notification's body and hands it to the daemon (`Gio.Notification.set_body`).
2. Existing helper: `GLib.markup_escape_text()`, the one #366 already uses for the menu labels; the guide's Reuse row names it for any string a qube controls. `qui/utils.py:83` escapes exception text the same way before markup.
3. Siblings: the seven callers (`backend.py` 357, 373, 388, 399, 412; `device_widget.py` 333, 371) format the description and, in the two error messages, the exception text into plain sentences; none passes markup on purpose. The microphone notification (`device_widget.py` 731-751) builds its own `Gio.Notification` with `<b>` around a qube name that qubesd validates; it doesn't use `emit_notification` and stays as it is.
4. Places this patch will change: one line in `emit_notification`.

## Options
A. `notification.set_body(GLib.markup_escape_text(message))` in `emit_notification`. One line; covers the seven messages, which all pass plain text, and the exception text in the two error messages; a later caller must respect that contract. The daemon gets valid markup that renders the literal text (`&` included, which today only renders by the daemon's plain-text fallback). Trade-off: a caller that wants markup in a body must build its own notification, as the microphone one does.
B. Escape `self.description` / `dev.description` at the seven format sites, and the exception at the two error sites: nine places doing the same job (C3.7), and a later caller is missed.
C. Escape in `backend.Device.description`: the data object would carry markup entities, the same objection the PR body gives for escaping `name` in the device object; marmarek wants the escape where the text is displayed.

Maintainers' preference: A. marmarek, 18:21 UTC: escape when displaying. The repository's reviewers ask for the simplest design (marmarta on #362: "has a one-line fix"; ben on #243: "a bit overengineered"). `GLib.markup_escape_text` at the sink is how #366 and `qui/utils.py` do it.

## Commits
Appended to the PR's two signed commits (fast-forward, no force-push, the reviewed history stays readable):
3. `qui-devices: escape device descriptions in notifications` (fix, one line). Body: the daemon renders body markup; the description comes from the qube.
4. `qui-devices: test notification bodies with markup characters`: one test in the existing `qui/tests/test_device_widget.py`, with its `tray` fixture, calling `DevicesTray.emit_notification(tray, ...)` as the file's other tests call the tray's methods, and `mock.patch.object(Gio.Notification, "set_body")` as the file already patches `add_button_with_target`. It asserts the body handed to the notification is the escaped text. Fails on the current head, passes with the fix.
Alternative rejected: squashing into the existing commits with a force-push. The notification body is a separate sink from the menu labels (C5.2: separate commits for separate changes), and the judge has just signed and pushed the two commits.

## Tests and proof
CI as the repository runs it (tests, pylint, mypy, black, the screenshot job) per commit, with the baseline of upstream `main` 364dc8a (446 passed, 1 skipped) and of the PR head. Three arms for the unit test: fails on the PR head, passes with the fix commit, fails again with the fix reverted; the expected body is a literal string. Live run on bare-metal Qubes OS 4.3.2 (perf2bm has the memory; LOCK and LOCK.display queued, SWAP.log, `rpm -V` clean at the end): 4.3.26 plus the fix commits, built with the spec in the Fedora 41 container as the earlier runs did. A throwaway qube publishes USB devices into its own QubesDB after the widget started: `<b><u>FAKE DOM0</u></b>` in the description, one with a bare `&`, and an ordinary name; dbus-monitor records the body each notification carries. Full-screen dom0 screenshots of the "Device available" and "Device removed" notifications: official package, patched, official again. An attach attempt from the widget's menu for the markup device, which fails because no hardware is behind it, captures the "Attaching device" and "Error" notifications with the exception text, before and after. Normal use: the ordinary device's notification reads the same before and after.

## Text
Body again from FACTS.md with prose_writer.py (menu labels and notifications), one cut-only round, style-check 0 FAIL. Order: visible symptom, cause and fix; the bold Testing and verification spoiler with the installed-package results, the normal-use check, one screenshot pair, limits and the proof link; the plain trace folds; the issue line; the disclosure sentence. Title unchanged, since both sinks are Pango markup; if the prose critic reads it as menu-only, `qui-devices: escape device names in menus and notifications [bug:low]`. Comment to marmarek after the shape round: added here, one verified result, the disclosure, queued after the revision.

## Choice
A, two appended commits. Round 1 (GPT 6.3 Astra) chose A as well; its three blocking points (three test arms with a literal expectation, the upstream baseline and the error notifications in the live run, the placement of verification in the text) are accepted and written into this plan; answers in round-1/RESPONSES.md.
