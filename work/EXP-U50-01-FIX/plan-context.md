# Context for the plan critique

## Thread QubesOS/qubes-issues#6768, comments since 16 Dec

### faycalbaklouti, 2026-12-17T03:03:59Z (comment 7793523233)

A compromised qube can put its own popup over the dom0 confirmation prompt for its qrexec call, while the prompt keeps the keyboard focus. The user's next Enter then approves the call to the preselected target, with the prompt still hidden under the override-redirect popup. I reproduced it on R4.3 with stock packages and a test rule that preselects a target.

This works only for `ask` rules with `default_target=` for a call the qube can make. The user also has to press Enter at least a second after the prompt took focus, without typing anything else first. qvm-copy and qvm-open-in-vm ask without a preselected target by default, so Enter does nothing there. But installs with sys-usb have `qubes.InputMouse * sys-usb dom0 ask default_target=dom0`, and sys-usb can start that call at any time. I didn't test that call, but approving it would let sys-usb send mouse events to dom0. The popup still has the sys-usb border colour.

I tested it with Xfce and the rule `qubes.Filecopy * untrusted-test @default ask default_target=vault-test`. In 10 of 10 trials the prompt was fully covered and still focused at the Enter press, and Enter approved the copy. KDE Plasma on X11 behaves the same when KWin gives the covered prompt the focus. Enter approved it in all 10 such trials. When KWin only marked the prompt as demanding attention, Enter approved none of 5. [The proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5aad26909bfbf5cde59ec616441f4978c71d1e99/proofs/QubesOS__qubes-issues__6768-prompt-under-qube-popup/README.md) has the logs, full-screen captures and test scripts.

On Xfce, the prompt stayed uncovered in all 10 trials after `qvm-features <qube> gui-override-redirect disabled` and a restart of the qube. I didn't try this workaround on KDE. With it, menus and tooltips of that qube open as normal windows.

The keep-above part of DemiMarie's plan could live in qubes-guid, next to the screen locker check. But qubes-guid runs that check only when the qube maps a popup. Both xfwm4 and KWin put a newly mapped keep-above window below a popup that is already shown, so qubes-guid would have to restack when the prompt appears. A qube with root can probably stop that, because qubes-guid reads each message body with a blocking read and half a message stalls it. I found that by reading the source and haven't tested it.

Instead, qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt. Such a check wouldn't rely on the qube's qubes-guid. But it would need X stacking queries in the agent, and it would cover only the confirmation prompts and leave them hidden. I tested neither design, on Xfce or on KDE.

Which layer would you want this in: qubes-guid, the policy agent, or somewhere else, such as the window manager?

<details><summary>Test runs (stock R4.3, Xfce)</summary>

dom0 packages: qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41, xfwm4-4.18.0-4.fc41. The popup was shown before the call or right after the prompt took focus, and the checker pressed Enter 1.4 s after the prompt took focus.

| Setting | Popup shown | Prompt fully covered at Enter | Prompt focused at Enter | Copy approved |
|---|---|---|---|---|
| stock | before the call | 5 of 5 | 5 of 5 | 5 of 5 |
| stock | after the prompt took focus | 5 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | before the call | 0 of 5 | 5 of 5 | 5 of 5 |
| gui-override-redirect disabled | after the prompt took focus | 0 of 5 | 0 of 5 | 0 of 5 |

```
stock/before-1: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-2: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-3: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-4: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/before-5: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-1: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-2: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-3: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-4: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
stock/after-5: covered 100% at Enter (max 100%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-1: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-2: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-3: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-4: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/before-5: covered 0% at Enter (max 0%), prompt focused, closed after Enter; policy: allowed to vault-test; vault-test got: testfile.txt
workaround/after-1: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-2: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-3: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-4: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
workaround/after-5: covered 0% at Enter (max 0%), prompt not focused, still open after Enter; policy: none; vault-test got: nothing
```

</details>

Written with AI assistance (finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, design analysis by Claude Fable 5.2 and Claude Opus 5.5, tests by Claude Opus 5.5 and GPT 6.3 Astra, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).


### marmarek, 2026-12-17T10:18:50Z (comment 7802721912)

> Instead, qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt.

If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen).

## Current code (main af105736), qrexec/tools/qrexec_policy_agent.py

```python
class GtkOneTimerHelper:
    # pylint: disable=too-few-public-methods
    def __init__(self, wait_seconds):
        self._wait_seconds = wait_seconds
        self._current_timer_id = 0
        self._timer_completed = False

    def _invalidate_timer_completed(self):
        self._timer_completed = False

    def _invalidate_current_timer(self):
        self._current_timer_id += 1

    def _timer_check_run(self, timer_id):
        if self._current_timer_id == timer_id:
            self._timer_run(timer_id)
            self._timer_completed = True
        else:
            pass

    def _timer_run(self, timer_id):
        raise NotImplementedError("Not yet implemented")

    def _timer_schedule(self):
        self._invalidate_current_timer()
        GLib.timeout_add(
            int(round(self._wait_seconds * 1000)),
            self._timer_check_run,
            self._current_timer_id,
        )

    def _timer_has_completed(self):
        return self._timer_completed


class FocusStealingHelper(GtkOneTimerHelper):
    def __init__(self, window, target_button, wait_seconds=1):
        GtkOneTimerHelper.__init__(self, wait_seconds)
        self._window = window
        self._target_button = target_button

        self._window.connect("window-state-event", self._window_state_event)

        self._target_sensitivity = False
        self._target_button.set_sensitive(self._target_sensitivity)

    def _window_changed_focus(self, window_is_focused):
        self._target_button.set_sensitive(False)
        self._invalidate_timer_completed()

        if window_is_focused:
            self._timer_schedule()
        else:
            self._invalidate_current_timer()

    def _window_state_event(self, window, event):
        assert (
            window == self._window
        ), "Window state callback called with wrong window"

        changed_focus = event.changed_mask & Gdk.WindowState.FOCUSED
        window_focus = event.new_window_state & Gdk.WindowState.FOCUSED

        if changed_focus:
            self._window_changed_focus(window_focus != 0)

        # Propagate event further
        return False

    def _timer_run(self, timer_id):
        self._target_button.set_sensitive(self._target_sensitivity)

    def request_sensitivity(self, sensitivity):
        if self._timer_has_completed() or not sensitivity:
            self._target_button.set_sensitive(sensitivity)

        self._target_sensitivity = sensitivity

    def can_perform_action(self):
        return self._timer_has_completed()


    def _clicked_ok(self, source):
        assert (
            source is not None
        ), "Called the clicked ok callback from no source object"

        if self._can_perform_action():
            self._confirmed = True
            self._close()

    def _clicked_cancel(self, button):
        assert (
            button == self._rpc_cancel_button
        ), "Called the clicked cancel callback through the wrong button"

        if self._can_perform_action():
            self._confirmed = False
            self._close()

    def _key_pressed(self, window, key):
        assert (
            window == self._rpc_window
        ), "Key pressed callback called with wrong window"

        if self._can_perform_action():
            if key.keyval == Gdk.KEY_Escape:
                self._confirmed = False
                self._close()

    def _show(self):
        self._rpc_window.set_keep_above(True)
        self._rpc_window.show_all()

    def _new_vm_list_modeler(self):
        return VMListModeler(self._entries_info)

    def _new_focus_stealing_helper(self):
        return FocusStealingHelper(self._rpc_window, self._rpc_ok_button, 1)

    async def confirm_rpc(self):
```
