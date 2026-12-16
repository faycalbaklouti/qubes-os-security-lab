# Round 1 (plan) responses, RESUBMIT-V3-desktop-linux-manager-366-notify (author Claude Fable 5.1)

Record correction (21:3x UTC): council.py ran with `--author anthropic/claude-opus-5-5`, but the plan and these answers were written by Claude Fable 5.1 (the session's transcript has `claude-fable-5-1` on every assistant message from 20:03 to 21:26 UTC). The critic, GPT 6.3 Astra, is of another family than the actual author as well.

Critic: GPT 6.3 Astra, 3 blocking points, 8 non-blocking points. Its choice (A, two appended commits) is the plan's choice.

## Blocking

1. Three arms for the unit test, literal expected body, not computed with the helper. Accepted. The test asserts the literal string `Device &lt;b&gt;x&lt;/b&gt; &amp; y is available.` for the message `Device <b>x</b> & y is available.`; the run records fail on the PR head (commit 810f446), pass with the fix commit, fail again with the fix commit reverted, all with the same test file (unit-and-ci.txt in the proof folder).
2. Upstream baseline and the error notifications. Accepted. The proof records upstream `main` at 364dc8a (the PR's base) with its CI baseline (446 passed, 1 skipped, from this lane's earlier run) and the PR head's result, and the live run adds an attach attempt from the widget's menu for the markup device, which fails because the published device has no hardware behind it: the "Attaching device" and "Error" notifications are captured with the official package and with the patched one, and the proof page checks that the description and the exception text read as text, with no entities visible.
3. Where verification goes. Accepted and added to the plan's text section: visible symptom, cause and fix; then `<details><summary><strong>Testing and verification</strong></summary>` with the installed-package results, the normal-use check, the screenshot pair, limits and the proof link; then the plain trace folds; then the issue line and the disclosure sentence.

## Non-blocking

4. Keep the change in `emit_notification`, no new helper or flag. Accepted; that is option A.
5. "Covers any later caller" claims too much. Accepted: the plan now says the seven callers pass plain text and a later caller must respect that contract; the daemon question is limited to the Xfce daemon dom0 ships (xfce4-notifyd 0.9.6, the one checked live).
6. Test in `test_device_widget.py`, assert the outgoing body. Accepted; that is the plan.
7. Two appended commits; the fix message says why the daemon must receive escaped text. Accepted; the commit body says the daemon renders body markup and the description comes from the qube.
8. Run the screenshot job too; the ampersand appears once, literally. Accepted: `qubes_config/tests/test_screenshots.py` runs with the other CI checks; the live log records the body the daemon received for the `&` device, and the proof page states that the daemon's plain-text fallback showed it before and the escaped body shows it after.
9. Plan wording of the problem. Accepted for the fact sheet: the symptom first (markup in a device description shows as formatting in the widget's notifications), the daemon versions and capability list in the proof.
10. Title. Rejected, with the reason: the title names the component and the behaviour, "escape device names before Pango markup", and both sinks are Pango markup (the menu labels through `set_markup()`, the notification body through the daemon's label, which xfce4-notifyd renders as Pango markup after its GMarkup pass). The commit subjects name the two places. If the prose round's critic reads the title as covering only the menu, the title changes to `qui-devices: escape device names in menus and notifications [bug:low]` in that round.
11. Shape round on the exact tree first, then the reply with the change and one verified result. Accepted.

## Choice

A, two appended commits (fix, then test). Next: code, CI per commit, three arms, live run, then round 2 (`--kind patch`) and round 3 (`--kind shape`).
