# EXP-U50-01-FIX lane notes

Lane model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL=claude-opus-5-5, provider anthropic); family.note: Fable unavailable at start (14:21:52Z).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T14:24Z (qubes-maintainer-review: posting mechanics, read before the texts)
guide read: qubes-core-qrexec (references/repos/qubes-core-qrexec.md) and family qrexec-ipc 2026-12-17T14:24Z

## Duplicate search (17 Dec, about 14:35 UTC)

- #6768 live (anonymous API): last comment is marmarek 7802721912 (10:18:50Z); nothing after it. Timeline cross-references: #6785 (closed, unrelated), #881 (open, GUI DoS), the tracker commit 5aad2690. No linked PR.
- QubesOS/qubes-core-qrexec PR search: `focus` 0 results, `6768` 0 results; our 8 PRs there (#256-#263) are about the daemon, agent idle wakeups, vchan buffers, RegisterArgument, RemoteVM target: none touches the confirmation prompt.
- JUDGE-QUEUE (items, claimed, done, held, held-archive, held-released, prejudge, verdicts): only EXP-U50-01-FABLE (the 03:04 UTC comment, done). held/EXP-U17-rev-03-sys-gui-gpu.md matched a keyword only (sys-gui-gpu). No PR item for the prompt.
- tracker docs/submissions.md: no #6768 or prompt PR row.
- Result: not a duplicate.

## Owner note (C1.2)

1. Owner: `FocusStealingHelper` in `qrexec/tools/qrexec_policy_agent.py`. It owns the one-second wait: the timer, the OK button sensitivity and `can_perform_action()`, which gates OK, Enter (entry activate and default button) and Escape/Cancel.
2. Existing parts: `GtkOneTimerHelper` (schedule/invalidate), `_window_changed_focus()` (the restart), fixtures `FocusStealingHelperMock` and `FocusStealingHelperTest` with `flush_gtk_events()` in `qrexec/tests/gtkhelpers.py`. No X11 code in the repository; the X idiom in the ecosystem is xcffib: qubes-app-shutdown-idle `idle_watcher_window.py` (SubstructureNotify on root, fd reader, QueryTree + GetWindowAttributes), qubes-core-admin-client `qvm_start_daemon.py` and `xcffibhelpers.py` (marmarek).
3. Siblings: the device attachment prompt (qubes-desktop-linux-manager `AttachmentConfirmationWindow`, 5c645d07) subclasses `RPCConfirmationWindow` and builds its helper with `_new_focus_stealing_helper()`, so it inherits the change. qubes-guid's `restack_windows()` walks `XQueryTree(root)` the same way (bottom to top).
4. Places this patch will change: `FocusStealingHelper` and the imports in `qrexec_policy_agent.py`; `rpm_spec/qubes-qrexec.spec.in` (Requires); `archlinux/PKGBUILD.in` (depends); `.gitlab-ci.yml` and `run-tests` (test deps). Tests: `FocusStealingHelperTest` in `qrexec/tests/gtkhelpers.py`.

## Must keep working (C1.5)

- Normal prompt use: a visible prompt with a preselected target is approved by Enter and by OK one second after it took focus; Escape and Cancel deny.
- Focus wait as before: Enter within one second of the prompt taking focus is ignored; a focus change restarts the wait.
- Prompt's own popups (target combo list, entry completion, tooltips) and dom0 windows (notifications, panel, menus, a second prompt) over the prompt don't block it.
- Qube windows that don't overlap the prompt, or sit below it, don't block it.
- The device attachment prompt (subclass) keeps working.
- The agent keeps running when windows disappear mid-check (BadWindow/BadDrawable).
- Prompts in a GuiVM (sys-gui) use the same code; python3-xcffib is there through qubes-gui-daemon.
- No X connection left open after a prompt closes.
