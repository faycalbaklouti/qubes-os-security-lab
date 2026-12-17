# EXP-U50-01-FIX lane notes

Lane model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL=claude-opus-5-5, provider anthropic); family.note: Fable unavailable at start (14:21:52Z).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T14:24Z (qubes-maintainer-review: posting mechanics, read before the texts)
skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T16:55Z, again after a context compaction. They should have been reloaded before the texts written after it (reply, PR body, README edits); the reread found the issue line should read `Related to ...` (D2.1), a claim that was only one hop from the linked page (now on the proof README), and that the restored body needed its own round (council step 5b), so body round 2 ran on the exact text. No code was edited after the compaction, so qubes-code-quality wasn't reloaded.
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

## Branch (17 Dec about 16:00 UTC)

`fix/prompt-wait-while-covered` on main af105736: 6207027 (fix), 4e95cf1 (tests), tree ceb0e83b8e0a4d566eb3736b8d60abe2ee5fec91. Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (the judge signs). Both commit messages: style-check commit-msg 0 failures, 0 warnings.

`git diff --numstat origin/main HEAD`: agent +168 -4, rpm spec +1, Debian control +1, PKGBUILD +1, .gitlab-ci.yml +1 -1, run-tests +1 -1; tests gtkhelpers.py +121, rpcconfirmation.py +24.

## Size (C3.1): 175 changed non-test lines (style-check shape), reason

The 5-line version (check only when the user acts) misses the wait after a popup goes away, which is what marmarek said the timer is for. Beyond that, each part answers a case that failed without it. GTK has no API that lists override-redirect windows, so the agent needs its own X connection and root-window events (about 40 lines with setup and teardown). Covers that come and go between two checks, or move over the prompt and back, need the per-window model kept from the events (round 2, points 1 and 2; about 45 lines). Cancel keeps the focus wait, so the cover wait is a second wait (round 1, point 3; about 20 lines). The approval path checks synchronously and refuses while events are unread (rounds 1 and 2; about 10 lines).

## Hunks, one reason each (C0.1)

- imports: GdkX11 for the prompt's X window id, xcffib for the window stack.
- pylint disable on the class: the helper now holds 11 attributes; `RPCConfirmationWindow` carries the same disable.
- `__init__`: state for the connection, the model, the cover wait; realize and unrealize hooks.
- `_window_realized()`: open the connection once the X server knows the prompt (display sync), select SubstructureNotify on the prompt's root, seed the model, watch the fd.
- `_window_unrealized()`: release the watch, the pending cover wait and the connection.
- `_check_cover()`: one batch per dispatch: find the prompt's top-level window and what lies below it, apply the events in order, restart the cover wait on a cover or a flash, hand leftover events to an idle callback.
- `_apply()`: keep geometry and map state per top-level window from the events.
- `_covers()`: mapped, not below the prompt, overlapping, `_QUBES_VMNAME` (or already destroyed).
- `_cover_wait_done()`, `_uncovered()`, `_timer_run()`, `request_sensitivity()`: OK becomes sensitive only when both waits are over.
- `can_confirm()`: the approval decision with the synchronous check; `_clicked_ok()` uses it, Cancel and Escape keep `can_perform_action()`.
- packaging and CI: python3-xcffib where the agent ships and where its tests run.

## One place per idea (C3.7)

- milliseconds from `_wait_seconds` (`int(round(self._wait_seconds * 1000))`): 1 place on base, 2 on head (the second wait needs its own GLib timeout; GtkOneTimerHelper schedules only its own timer).
- OK sensitivity decisions: 2 on base (`_timer_run()`, `request_sensitivity()`), 2 on head (`_cover_wait_done()` calls `request_sensitivity()`).
- rectangle overlap: 0 on base, 1 on head (`_covers()`).
- walk from the prompt's window to its top-level window: 0 on base, 1 on head (`_check_cover()`).
- `GLib.source_remove` of the cover wait: 0 on base, 2 on head (a new cover in `_check_cover()`, and unrealize).
- tests: one X connection in `setUp()`, one `map_x_window()` helper shared by gtkhelpers.py and rpcconfirmation.py.

## Review findings, triage (C3.8)

Round 1 (plan): all four blocking points led to (a) fixed in the owner (`FocusStealingHelper`), the dependency point answered with evidence. Round 2 (patch): points 1 to 4 (a) fixed in the owner; point 5 is the live proof. Shortstat before round 2: +239 -6 in 8 files; after: +318 -6. The growth is the window model (points 1 and 2), the idle hand-off (point 3) and the approval-path test (point 4).

## Tests and arms (C4.2, C4.6), Fedora 41 image with the .gitlab-ci.yml packages plus python3-xcffib

| tree | xvfb-run ./run-tests | lint (black 26.5.1 -l80, pylint-3) |
|---|---|---|
| main af105736 | 404 passed | clean |
| fix commit only | 404 passed | clean |
| head | 409 passed, no traceback in the log | clean |
| main + tests commit (arm 1) | the 5 new tests fail: 4 on behaviour (OK sensitive while covered; `_confirmed` True after OK and Enter over a covered prompt), 1 by missing `can_confirm()` | - |
| head with the fix reverted (arm 3) | the same 5 fail | - |
| head with only `_clicked_ok()` back on `_can_perform_action()` | 1 fails: `test_lifecycle_covered_ok_cancel` (`_confirmed` True) | - |

Head also passes `env TERM=dumb ./run-vim-tests` and `make -C fuzz test`. Black 25.1.0 would reformat 6 files on main that this branch doesn't touch; CI's lint job uses the distro black (26.5.1), which leaves all 43 files unchanged.

## Round 3 (shape, verdict shrink) and after

Both blocking points (a) fixed in the owner: bounded reads (`_read_events()`, 100 events per dispatch, the rest via the idle callback) and no stacking filter for earlier events. Non-blocking: `list()` dropped; the refusal while events are unread kept (reason in round-3/RESPONSES.md). Shortstat: +318 -6 before, +328 -6 after (agent +175 -4, tests +167). New tests `test_qube_window_lowered_below_prompt` (fails with round 3's agent) and `test_qube_window_after_many_events`. Branch now e03df8f (fix), a9b0d8e (tests), tree 7e7af6c7a0b40073c296b864dd6ac28127184c67: main 404, fix commit 404, head 411 passed; lint, vim and fuzz clean; arms: 7 fail on main+tests and with the fix reverted, 1 with only the OK gate reverted, 1 with round 3's agent. Round 4 needs GRANT-ROUND-4 (council.py MAX_ROUND 3); the item is held.

Known edge, not handled in code: a mapped window that the window manager reparents back to the root (for example while the window manager restarts) isn't in the model until its next map or configure event, so it doesn't count as a cover until then. A qube can't cause that.

## Incident on perf3bm: lock descriptors (17 Dec)

The policy agents that run.sh restarted inherited the script's lock descriptors (fd 8 LOCK, fd 9 LOCK.display), so the restored agent held both locks after the run: 15:44Z to 15:56Z (pid 1592220) and 16:03Z to 16:09Z (pid 2010904), until another lane restarted the agent without them. Fixed in run.sh: the agent, the GUI launcher and the screensaver poker start with fd 8 and 9 closed, and every agent line reports its lock descriptors. A NOTE line is in SWAP.log (16:20:20Z).

## Final bare-metal run (17 Dec 16:33 to 16:40 UTC, perf3bm, boot_id 7824a2b8, ksm=0)

Fix arm on the module of the final fix commit e03df8f (sha256 e80b5051..., the 4.3.15 build carrying it). 42 trials, results identical to the earlier run: official 4.3.15 approved 10 of 10 covered prompts and 5 of 5 Enters 0.4 s after the popup went away; the patched build approved none of the covered ones (Escape refused 10 of 10), ignored the early Enter 5 of 5 and approved at 1.5 s 5 of 5; no-popup Enter and Escape 3 of 3 each in both. Agent descriptors 14 before and after each arm, 0 on the locks. Teardown clean (official package back, rpm -V clean, qubes and policy removed). Data in the proof folder's e2e/, made into e2e/summary.txt by scripts/summarize.py; captures viewed.

The bundle was still the round-3 one (head 4e95cf1); rebuilt from the final branch at 16:4x UTC: head a9b0d8e, tree 7e7af6c7, prerequisite af105736, checked by fetching it into a fresh clone.

## style-check --kind shape (head): 0 failures, 2 warnings

- size: 175 changed non-test lines; reason above.
- private: 9 added test lines use `_` names. Both test files reach their fixtures this way already: `_lifecycle_click()` clicks `_rpc_ok_button` and reads `_confirmed`, and `FocusStealingHelperTest` drives `_simulate_focus()`. The assertions check the OK button and the confirmation result.
