# Context for the shape review (EXP-U50-01-FIX, round 4)

QubesOS/qubes-core-qrexec, base main af105736920a. Branch fix/prompt-wait-while-covered: e03df8f (fix), a9b0d8e (tests), tree 7e7af6c7a0b40073c296b864dd6ac28127184c67. This tree is the one that ships.

## What the maintainer asked for

marmarek on QubesOS/qubes-issues#6768 (comment 7802721912), quoting the proposal "qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt": "If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen)."

## What the earlier rounds required (all by GPT 6.3 Astra; RESPONSES.md in rounds 1 and 2)

- Round 1 (plan): the wait must be uninterrupted, not a check of the final stack; the approval path must not depend on GLib source order; Cancel and Escape keep the existing focus wait; justify the dependency.
- Round 3 (shape, verdict shrink): bound the event reads per dispatch, and stop applying the final stacking order to earlier events. Both fixed (round-3/RESPONSES.md): `_read_events()` reads at most 100 events, the rest go to the idle callback; the transient check passes no stacking filter. New tests `test_qube_window_after_many_events` and `test_qube_window_lowered_below_prompt`; the `list()` around `self._windows` is gone.
- Round 2 (patch): a popup that comes and goes or moves over the prompt and back between two checks must restart the wait, from the positions it really had; unrelated windows (unmapped windows being configured, dom0 popups elsewhere) must not; the event handling must not loop without bound inside one dispatch; a test must go through `_clicked_ok()`.
- Why each part exists: GTK has no API that lists override-redirect windows (`Gdk.Screen.get_window_stack()` reads `_NET_CLIENT_LIST_STACKING`, managed windows only; `visibility-notify-event` is unreliable under compositing), so the agent opens its own xcffib connection, as qvm-start-daemon and the idle watcher of qubes-app-shutdown-idle do. The per-window model (`_apply()`) answers the round-2 transient cases. The second wait (`_cover_wait`) keeps Cancel on the focus wait. `can_confirm()` does the synchronous check.

## Tests and live results

- `xvfb-run ./run-tests`: main 404 passed; fix commit 404; head 411. Lint (black 26.5.1 -l80, pylint-3): clean on main, the fix commit and head. Vim and fuzz jobs pass on head.
- The seven new tests fail on main and with the fix reverted (six on behaviour, one on the missing `can_confirm()`); with only `_clicked_ok()` reverted, `test_lifecycle_covered_ok_cancel` fails; with round 3's agent, `test_qube_window_lowered_below_prompt` fails.
- Bare-metal Qubes OS 4.3.2 (Xfce, KSM off), official qubes-core-qrexec 4.3.15 against a 4.3.15 build with this exact agent code: the same harness ran 21 trials per arm (official 4.3.15, then the patched build; the agent restarted for each):

| trial | official 4.3.15 | patched 4.3.15 |
|---|---|---|
| popup shown before the call, Enter 1.5 s after the prompt took focus (5) | prompt fully covered and focused; Enter approved 5 of 5 | Enter refused 5 of 5; Escape then refused the call 5 of 5 |
| popup shown right after the prompt took focus (5) | Enter approved 5 of 5 | Enter refused 5 of 5; Escape refused the call 5 of 5 |
| popup gone after 2 s; Enter 0.4 s and 1.5 s after (5) | approved by the 0.4 s Enter 5 of 5 | 0.4 s Enter refused, 1.5 s Enter approved, 5 of 5 |
| no popup, Enter (3) | approved 3 of 3 | approved 3 of 3 |
| no popup, Escape (3) | refused 3 of 3 | refused 3 of 3 |

The agent had 16 open file descriptors before and after each arm's trials.

## Mechanical shape check (style-check --kind shape): 0 failures, 2 warnings

- size: about 182 changed non-test lines. Reason in the lane note: the 5-line action-time check misses the wait after a popup goes away; the X connection and events (about 40 lines), the window model (about 45), the second wait (about 20) and the synchronous approval check (about 10) each answer a case that failed without it.
- private: 9 added test lines use `_` names, as the existing fixtures in both files do.
