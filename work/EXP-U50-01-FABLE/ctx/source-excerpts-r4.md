# Source excerpts for round 4 (read 15 Dec 2026 from the lab mirrors of upstream)

## qubes-gui-daemon 4d8c251, gui-daemon/xside.c:5395-5418 (main loop)
```c
            ghandles.reload_requested = 0;
        }
        do {
            busy = 0;
            if (XPending(ghandles.display)) {
                process_xevent(&ghandles);
                busy = 1;
            }
            if (libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr)) {
                handle_message(&ghandles);
                busy = 1;
            }
            if (ghandles.ebuf_max_delay > 0) {
                ebuf_release_xevents(&ghandles);
            }
        } while (busy);
        if (ghandles.ebuf_max_delay > 0) {
            wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, ghandles.ebuf_next_timeout);
        } else {
            wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, VCHAN_DEFAULT_POLL_DURATION);
        }
    }
    return 0;
}
```

## include/txrx.h:29-30 and gui-common/txrx-vchan.c:94-108
```c
int read_data(libvchan_t *vchan, char *buf, int size);
#define read_struct(vchan, x) read_data(vchan, (char*)&x, sizeof(x))
int read_data(libvchan_t *vchan, char *buf, int size)
{
    int written = 0;
    int ret;
    while (written < size) {
        while (!libvchan_data_ready(vchan))
            wait_for_vchan_or_argfd_once(vchan, -1, 1000);
        ret = libvchan_read(vchan, buf + written, size - written);
        if (ret <= 0)
            handle_vchan_error(vchan, "read data");
        written += ret;
    }
//      fprintf(stderr, "read %d bytes\n", size);
    return size;
}
```
handle_message() reads every body with read_struct(g->vchan, ...), for example xside.c:1491, 1776, 3461.

## qubes-core-qrexec 71d1121, qrexec/tools/qrexec_policy_agent.py
FocusStealingHelper (304-349): OK button insensitive until the window has had focus for wait_seconds=1; focus loss restarts it.
```python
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
...
    def _key_pressed(self, window, key):
        assert (
            window == self._rpc_window
        ), "Key pressed callback called with wrong window"

        if self._can_perform_action():
            if key.keyval == Gdk.KEY_Escape:
                self._confirmed = False
                self._close()

...
    def _entry_activate(self, activation_trigger, combo, entry_box, whitelist):
        name = self._get_valid_qube_name(combo, entry_box, whitelist)

        if name:
            activation_trigger(entry_box)
...

    def _show(self):
        self._rpc_window.set_keep_above(True)
        self._rpc_window.show_all()
```
Enter in the pre-filled target entry fires its activate handler (_entry_activate, connected at 221-229), which confirms once the guard allows it.

## qubes-mgmt-salt-dom0-virtual-machines e0836d5, qvm/sys-usb.sls:96-125
```
  pkg.installed: []

{% if salt['pillar.get']('qvm:sys-usb:mouse-action', 'ask') == 'ask' %}
{% set mouse_action = 'ask default_target=dom0' %}
{% elif salt['pillar.get']('qvm:sys-usb:mouse-action', 'ask') == 'allow' %}
{% set mouse_action = 'allow' %}
{% else %}
{% set mouse_action = 'deny' %}
{% endif %}

{% if salt['pillar.get']('qvm:sys-usb:keyboard-action', 'deny') == 'ask' %}
{% set keyboard_action = 'ask default_target=dom0' %}
{% elif salt['pillar.get']('qvm:sys-usb:keyboard-action', 'deny') == 'allow' %}
{% set keyboard_action = 'allow' %}
{% else %}
{% set keyboard_action = 'deny' %}
{% endif %}

# Setup Qubes RPC policy
sys-usb-input-proxy:
  file.managed:
    - name: /etc/qubes/policy.d/50-config-input.policy
    - contents: |
        qubes.InputMouse * {{ salt['pillar.get']('qvm:sys-usb:name', 'sys-usb') }} dom0 {{ mouse_action }}
        qubes.InputKeyboard * {{ salt['pillar.get']('qvm:sys-usb:name', 'sys-usb') }} dom0 {{ keyboard_action }}
        # not configurable by this state
        qubes.InputTablet * {{ salt['pillar.get']('qvm:sys-usb:name', 'sys-usb') }} dom0 deny
    - require:
      - pkg:       qubes-input-proxy
```
