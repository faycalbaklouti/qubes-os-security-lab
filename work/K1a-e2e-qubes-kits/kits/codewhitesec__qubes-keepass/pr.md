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

### Traces

One run on Qubes OS 4.3.2 on real hardware, Xfce/xfwm4 (`kp-run.sh` below). Raw logs, whole-screen captures and the recording: <PROOF_URL>

<details><summary>Environment, vault check and the diff under test</summary>

````text
### environment
Sat Dec 12 01:15:56 PM UTC 2026
Qubes release 4.3.2 (R4.3)
xfwm4-4.18.0-4.fc41.x86_64
xprop-1.2.7-2.fc41.x86_64
xdotool-3.20211022.1-6.fc41.x86_64
window manager: 2169 xfwm4
i3: not installed in this dom0
policy: custom.QubesKeepass * e2e-k1a-kpvault e2e-k1a-kpapp allow notify=yes
vault: keepassxc-2.8.0-2.fc44.x86_64 rofi-2.0.0-2.fc44.x86_64 python3-gobject-3.56.3-1.fc44.x86_64  secret service owner: Comm=keepassxc
app: xclip-0.13-26.git11cba61.fc44.x86_64 service: xclip -selection clipboard

### vault: (re)start KeePassXC with the test database unlocked, auto-lock off
secret service owner: Comm=keepassxc
entries exposed through the Secret Service: 1
18a19
>     # i3 prints "window id # 0x1400003", xfwm4 "window id # 0x1400003, 0x0"
20c21,22
<     echo ${ID##* }
---
>     ID=${ID#*# }
>     echo ${ID%%,*}
````
</details>
<details><summary>Before: upstream script (bash -x), then the app qube's clipboard</summary>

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
<details><summary>After: patched script (bash -x), rofi, Return, clipboard, clear after timeout</summary>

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
<details><summary>Test scripts (kp-run.sh, kp-shot.sh, vault-setup.sh)</summary>

````bash
==> kp-run.sh <==
#!/bin/bash
# K1a end-to-end test of codewhitesec/qubes-keepass on Qubes OS 4.3 (Xfce/xfwm4).
# Run as root in dom0 under: flock /root/e2e/LOCK bash kp-run.sh
set -u
K=/root/e2e/K1a/kp; W=/var/tmp/k1a-kp; VAULT=e2e-k1a-kpvault; APP=e2e-k1a-kpapp
ENV="XAUTHORITY=/run/lightdm/user/xauthority DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user PATH=/usr/local/bin:/usr/bin:/bin"
say() { echo; echo "### $*"; }
rm -rf $W; mkdir -p $W/out
for v in stock patched; do mkdir -p $W/$v; sed "s/^VAULT='vault'/VAULT='$VAULT'/" $K/$v/qubes-keepass-dom0.sh > $W/$v/qubes-keepass-dom0.sh; chmod 755 $W/$v/qubes-keepass-dom0.sh; done
cp $K/kp-shot.sh $K/../grab.sh $W/; touch $W/events.log; chown -R user: $W
say environment
date -u; cat /etc/qubes-release; rpm -q xfwm4 xprop xdotool
echo "window manager: $(pgrep -a xfwm4 | head -1)"; command -v i3 || echo "i3: not installed in this dom0"
echo "policy: $(grep QubesKeepass /etc/qubes/policy.d/29-e2e-k1a.policy)"
qvm-run -q -p $VAULT 'echo "vault: $(rpm -q keepassxc rofi python3-gobject | tr "\n" " ") secret service owner: $(busctl --user status org.freedesktop.secrets 2>/dev/null | grep ^Comm=)"'
qvm-run -q -p $APP 'echo "app: $(rpm -q xclip) service: $(cat /usr/local/etc/qubes-rpc/custom.QubesKeepass | tail -1)"'
say "vault: (re)start KeePassXC with the test database unlocked, auto-lock off"
qvm-run -q -p $VAULT 'bash -s' <<'S'
pkill -x keepassxc; sleep 2
# README: gnome-keyring must not be the Secret Service provider. On this
# Fedora 44 template it runs as a systemd user unit (also D-Bus activated),
# so it is stopped and masked for the session instead of hiding its autostart.
systemctl --user mask --now gnome-keyring-daemon.service gnome-keyring-daemon.socket >/dev/null 2>&1
pkill -f gnome-keyring-daemon; sleep 1
cat > ~/.config/keepassxc/keepassxc.ini <<'I'
[General]
ConfigVersion=2
UpdateCheckMessageShown=true

[FdoSecrets]
Enabled=true
ShowNotification=false
ConfirmAccessItem=false

[Security]
LockDatabaseIdle=false
LockDatabaseScreenLock=false
LockDatabaseMinimize=false

[GUI]
MinimizeOnStartup=true
I
(echo k1a-db-password | setsid nohup keepassxc --pw-stdin /home/user/k1a.kdbx >/tmp/kp.log 2>&1 &)
sleep 12
echo "secret service owner: $(busctl --user status org.freedesktop.secrets 2>/dev/null | grep ^Comm=)"
echo "entries exposed through the Secret Service: $(secret-tool search --all Title 'Test Login' 2>/dev/null | grep -c '^label')"
S
diff $K/stock/qubes-keepass-dom0.sh $K/patched/qubes-keepass-dom0.sh
qvm-run -q $APP "xterm -T 'K1A KP APP' -geometry 60x10+150+420 -bg white -fg black -e sh -c 'echo app qube window; sleep 100000'" &
sleep 6
runuser -u user -- env $ENV bash -c "nohup bash $W/grab.sh $W/frames >/dev/null 2>&1 &"
for v in stock patched; do
  say "$v qubes-keepass-dom0.sh"
  runuser -u user -- env $ENV bash $W/kp-shot.sh $v
done
touch $W/frames/STOP; sleep 2; echo "video frames: $(ls $W/frames | grep -c png)"
qvm-run -q $APP 'pkill xterm'
rm -rf $K/out $K/frames; cp -a $W/out $K/out; cp -a $W/frames $K/frames; cp $W/events.log $K/events.log; rm -rf $W

==> kp-shot.sh <==
#!/bin/bash
# Runs as "user" in the dom0 X session. usage: kp-shot.sh <variant: stock|patched>
# Focuses a window of the app qube and runs qubes-keepass-dom0.sh, as the
# README's FAQ describes ("sleep 5 && qubes-keepass-dom0.sh"), then presses
# Return in the rofi prompt if one appears.
V=$1; W=/var/tmp/k1a-kp; O=$W/out; APP=e2e-k1a-kpapp
q() { qvm-run -q -p "$APP" "$1"; }
ev() { echo "$(date +%s.%N) $*" >> /var/tmp/k1a-kp/events.log; }
timeout 5 xfce4-screensaver-command --deactivate >/dev/null 2>&1
q 'printf clipboard-before-test | DISPLAY=:0 xclip -selection clipboard >/dev/null 2>&1'
echo "app qube clipboard before: $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
WIN=$(timeout 10 xdotool search --name 'K1A KP APP' | head -1)
ev "title: $V qubes-keepass-dom0.sh"; ev "scripted focus: [$APP] K1A KP APP"; timeout 10 xdotool windowactivate --sync "$WIN"; sleep 1
echo "focused: $(timeout 5 xprop -root _NET_ACTIVE_WINDOW)"
echo "focused window: $(timeout 5 xprop -id "$WIN" _QUBES_VMNAME _QUBES_LABEL | tr '\n' ' ')"
echo "--- bash -x qubes-keepass-dom0.sh ($V)"
ev "command (keyboard shortcut): qubes-keepass-dom0.sh"
timeout 120 bash -x $W/$V/qubes-keepass-dom0.sh > $O/$V-trace.log 2>&1 &
SP=$!
R=""
for i in $(seq 1 30); do
  R=$(timeout 5 xdotool search --class rofi 2>/dev/null | head -1)
  [ -n "$R" ] && break
  kill -0 $SP 2>/dev/null || { sleep 1; R=$(timeout 5 xdotool search --class rofi 2>/dev/null | head -1); break; }
  sleep 0.5
done
sleep 2
timeout 10 gm import -window root "$O/$V-1-after-trigger.png"
if [ -n "$R" ]; then
  echo "rofi window from the vault appeared: $R $(timeout 5 xprop -id "$R" WM_CLASS _QUBES_VMNAME | tr '\n' ' ')"
  ev "scripted focus: rofi window"; timeout 5 xdotool windowactivate --sync "$R"; sleep 0.5; ev "keys: Return"; timeout 5 xdotool key Return
  sleep 2.5
  echo "app qube clipboard after Return: $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
  timeout 10 gm import -window root "$O/$V-2-after-return.png"
else
  echo "no rofi window appeared within 15 s"
  echo "app qube clipboard: $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
fi
wait $SP; echo "qubes-keepass-dom0.sh exit status: $?"
echo "--- trace"; cat $O/$V-trace.log
sleep 12
echo "app qube clipboard 12 s later (ini timeout = 10): $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"

==> vault-setup.sh <==
#!/bin/bash
# Runs as "user" in the throwaway vault qube. Builds a test KeePassXC
# database with one entry, exposes its root group to KeePassXC's Secret
# Service integration (what the README has you do in the database settings),
# and writes the KeePassXC settings the README asks for.
set -eu
P=k1a-db-password
cd ~; rm -f k1a.kdbx k1a.xml
printf '%s\n%s\n' "$P" "$P" | keepassxc-cli db-create -q -p k1a.kdbx
printf '%s\n%s\n' "$P" "e2e-secret-pw-4711" | keepassxc-cli add -q -u alice --url https://example.test -p k1a.kdbx "Test Login" 
printf '%s\n' "$P" | keepassxc-cli export -q -f xml k1a.kdbx > k1a.xml
python3 - <<'PY'
import base64, uuid, xml.etree.ElementTree as ET
t = ET.parse("k1a.xml"); r = t.getroot()
g = r.find("Root/Group/UUID").text
gid = "{%s}" % uuid.UUID(bytes=base64.b64decode(g))
meta = r.find("Meta"); cd = meta.find("CustomData")
if cd is None: cd = ET.SubElement(meta, "CustomData")
it = ET.SubElement(cd, "Item"); ET.SubElement(it, "Key").text = "FDO_SECRETS_EXPOSED_GROUP"; ET.SubElement(it, "Value").text = gid
t.write("k1a.xml", encoding="utf-8", xml_declaration=True)
print("exposed group", gid)
PY
rm -f k1a.kdbx
printf '%s\n%s\n' "$P" "$P" | keepassxc-cli import -q -p k1a.xml k1a.kdbx
rm -f k1a.xml
printf '%s\n' "$P" | keepassxc-cli ls -q k1a.kdbx
mkdir -p ~/.config/keepassxc ~/.local/bin
cat > ~/.config/keepassxc/keepassxc.ini <<'I'
[General]
ConfigVersion=2
UpdateCheckMessageShown=true

[FdoSecrets]
Enabled=true
ShowNotification=false
ConfirmAccessItem=false
I
````
</details>
<details><summary>Supporting: real xfwm4 4.18.0 and i3 4.24 under Xvfb in a Fedora 41 container (qvm-run stubbed)</summary>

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
