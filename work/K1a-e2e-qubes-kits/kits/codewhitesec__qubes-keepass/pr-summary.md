Title: Find the focused window on Xfce

`qubes-keepass-dom0.sh` does nothing on Xfce, the default Qubes desktop (#10). xfwm4 reports `_NET_ACTIVE_WINDOW` with two values, so `get_id` takes the last word and returns `0x0`:

```
$ xprop -root _NET_ACTIVE_WINDOW
_NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0     # xfwm4 (Qubes OS 4.3)
_NET_ACTIVE_WINDOW(WINDOW): window id # 0x80000c          # i3
```

The script then reads no `_QUBES_VMNAME` and exits without calling `qvm-run`. This change takes the first window id after `# ` and drops anything after a comma, so both formats work.

Fixes #10

Tested end to end on Qubes OS 4.3.2 (real hardware, Xfce with xfwm4 4.18.0): a vault qube with KeePassXC 2.8.0 (Secret Service on, test database unlocked), rofi 2.0.0 and `qubes-keepass.py`/`.ini` from this repo, an app qube with the README's `custom.QubesKeepass` service, and the README's dom0 policy rule. With a window of the app qube focused I ran the dom0 script as the README's FAQ suggests, then pressed Return in the rofi prompt.

| | Before | After |
|---|---|---|
| `get_id` result | `0x0` | `0x58001a8` (the focused window) |
| rofi prompt from the vault | doesn't appear | appears, lists the entry |
| password in the app qube's clipboard after Return | no (unchanged) | yes, cleared again after the configured 10 s |

Not run: i3. It isn't installed in this dom0, so the i3 format was only checked with real i3 4.24 under Xvfb (the script prints the right id there before and after). Setup differences from the README: on the Fedora 44 template `gnome-keyring-daemon` runs as a systemd user unit, so I stopped and masked that unit in the vault instead of editing its autostart file, and I turned off KeePassXC's idle auto-lock for the test.

After the change, the rofi prompt from the vault on the real dom0 screen:

![after: rofi prompt from the vault](<IMG_URL:out/patched-1-after-trigger.png>)

Whole-screen recording of both runs, upstream then patched (captions show the scripted steps and keys; there are no mouse clicks):

<VIDEO:qubes-keepass-xfce-before-and-after-patch.webm>

Written with AI assistance.
