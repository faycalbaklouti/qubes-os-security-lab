Title: Find the focused window on Xfce [bug:mid]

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

![after: rofi prompt from the vault](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/out/patched-1-after-trigger.png)

Full logs, test scripts, whole-screen captures and a screen recording: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md)

<details><summary>Before: upstream script (bash -x), then the app qube clipboard</summary>

````text
### stock qubes-keepass-dom0.sh
app qube clipboard before: clipboard-before-test
focused: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0
focused window: _QUBES_VMNAME(STRING) = "e2e-k1a-kpapp" _QUBES_LABEL(CARDINAL) = 4 
--- bash -x qubes-keepass-dom0.sh (stock)
no rofi window appeared within 15 s
app qube clipboard: clipboard-before-test
qubes-keepass-dom0.sh exit status: 0
--- trace
+ VAULT=e2e-k1a-kpvault
+ VERSION='qubes-keepass v1.2.2'
+ main
+ set -e
+ set -x
+ qvm-check --running -q e2e-k1a-kpvault
+ '[' 0 -ne 0 ']'
++ get_id
+++ xprop -root _NET_ACTIVE_WINDOW
++ local 'ID=_NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0'
++ echo 0x0
+ local ID=0x0
++ get_xprop 0x0 '_QUBES_VMNAME(STRING)' str
++ local ID=0x0
++ local 'PROP=_QUBES_VMNAME(STRING)'
++ local TYPE=str
+++ xprop -id 0x0
+++ grep '_QUBES_VMNAME(STRING)'
xprop: error: Invalid window id format: 0x0.
++ local VALUE=
++ '[' str == str ']'
++ VALUE=
++ echo
+ local VM=
++ get_xprop 0x0 '_QUBES_LABEL(CARDINAL)' int
++ local ID=0x0
++ local 'PROP=_QUBES_LABEL(CARDINAL)'
++ local TYPE=int
+++ xprop -id 0x0
+++ grep '_QUBES_LABEL(CARDINAL)'
xprop: error: Invalid window id format: 0x0.
++ local VALUE=
++ '[' int == str ']'
++ '[' int == int ']'
++ echo
+ local LABEL=
+ '[' -n '' ']'
app qube clipboard 12 s later (ini timeout = 10): clipboard-before-test
````

</details>
<details><summary>After: this branch (bash -x), rofi, Return, clipboard, cleared after the timeout</summary>

Exit status 124 is the test harness timing out after 120 s: `qvm-run` keeps waiting for `qubes-keepass.py` in the vault after the copy. Upstream behaves the same once it gets that far; from a keyboard shortcut this runs in the background.

````text
### patched qubes-keepass-dom0.sh
app qube clipboard before: clipboard-before-test
focused: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0
focused window: _QUBES_VMNAME(STRING) = "e2e-k1a-kpapp" _QUBES_LABEL(CARDINAL) = 4 
--- bash -x qubes-keepass-dom0.sh (patched)
rofi window from the vault appeared: 79692235 WM_CLASS(STRING) = "e2e-k1a-kpvault:rofi", "e2e-k1a-kpvault:Rofi" _QUBES_VMNAME(STRING) = "e2e-k1a-kpvault" 
app qube clipboard after Return: e2e-secret-pw-4711
qubes-keepass-dom0.sh exit status: 124
--- trace
+ VAULT=e2e-k1a-kpvault
+ VERSION='qubes-keepass v1.2.2'
+ main
+ set -e
+ set -x
+ qvm-check --running -q e2e-k1a-kpvault
+ '[' 0 -ne 0 ']'
++ get_id
+++ xprop -root _NET_ACTIVE_WINDOW
++ local 'ID=_NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0'
++ ID='0x58001a8, 0x0'
++ echo 0x58001a8
+ local ID=0x58001a8
++ get_xprop 0x58001a8 '_QUBES_VMNAME(STRING)' str
++ local ID=0x58001a8
++ local 'PROP=_QUBES_VMNAME(STRING)'
++ local TYPE=str
+++ xprop -id 0x58001a8
+++ grep '_QUBES_VMNAME(STRING)'
++ local 'VALUE=_QUBES_VMNAME(STRING) = "e2e-k1a-kpapp"'
++ '[' str == str ']'
++ VALUE='e2e-k1a-kpapp"'
++ echo e2e-k1a-kpapp
+ local VM=e2e-k1a-kpapp
++ get_xprop 0x58001a8 '_QUBES_LABEL(CARDINAL)' int
++ local ID=0x58001a8
++ local 'PROP=_QUBES_LABEL(CARDINAL)'
++ local TYPE=int
+++ xprop -id 0x58001a8
+++ grep '_QUBES_LABEL(CARDINAL)'
++ local 'VALUE=_QUBES_LABEL(CARDINAL) = 4'
++ '[' int == str ']'
++ '[' int == int ']'
++ echo 4
+ local LABEL=4
+ '[' -n e2e-k1a-kpapp ']'
+ '[' -n 4 ']'
+ qvm-run --no-shell e2e-k1a-kpvault /home/user/.local/bin/qubes-keepass.py e2e-k1a-kpapp --trust-level 4
Running '/home/user/.local/bin/qubes-keepass.py' on e2e-k1a-kpvault
app qube clipboard 12 s later (ini timeout = 10): 
video frames: 306
rc=0
````

</details>
<details><summary>xfwm4 and i3 under Xvfb in a Fedora 41 container (qvm-run stubbed)</summary>

````text
==> pre-fix-xfwm4.log <==
wm=xfwm4 xfwm4-4.18.0-5.fc41.x86_64 i3-4.24-3.fc41.x86_64 
root: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x60000c, 0x0
focused window: 0x60000c _QUBES_VMNAME = "work" _QUBES_LABEL = 3 
script rc=0
trace: + local ID=0x0
calls: qvm-check|--running|-q|vault| 
RESULT wm=xfwm4: FAIL (focused qube not detected, nothing happens)

==> post-fix-xfwm4.log <==
wm=xfwm4 xfwm4-4.18.0-5.fc41.x86_64 i3-4.24-3.fc41.x86_64 
root: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x60000c, 0x0
focused window: 0x60000c _QUBES_VMNAME = "work" _QUBES_LABEL = 3 
script rc=0
trace: + local ID=0x60000c
trace: + qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
RESULT wm=xfwm4: PASS (qubes-keepass started for qube 'work', trust level 3)

==> pre-fix-i3.log <==
wm=i3 xfwm4-4.18.0-5.fc41.x86_64 i3-4.24-3.fc41.x86_64 
root: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x80000c
focused window: 0x80000c _QUBES_VMNAME = "work" _QUBES_LABEL = 3 
script rc=0
trace: + local ID=0x80000c
trace: + qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
RESULT wm=i3: PASS (qubes-keepass started for qube 'work', trust level 3)

==> post-fix-i3.log <==
wm=i3 xfwm4-4.18.0-5.fc41.x86_64 i3-4.24-3.fc41.x86_64 
root: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x80000c
focused window: 0x80000c _QUBES_VMNAME = "work" _QUBES_LABEL = 3 
script rc=0
trace: + local ID=0x80000c
trace: + qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
RESULT wm=i3: PASS (qubes-keepass started for qube 'work', trust level 3)

==> shellcheck.log <==
no new shellcheck warnings (6 pre-existing)
````

</details>

Written with AI assistance.
