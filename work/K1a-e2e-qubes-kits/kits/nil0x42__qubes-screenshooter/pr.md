Title: [low priority] Don't send the screenshot if border or EXIF stripping fails

If `xwininfo` or ImageMagick is missing, or `mogrify` fails, both scripts still move the screenshot to the qube. The image then keeps the window border, so the title bar with the qube name and the label color end up in the shared file, and the "Screenshot sent" notification tells the user all went well.

The README asks Qubes 4.2+ users to install `xwininfo` and `ImageMagick`, so anyone who skipped that step gets unstripped screenshots without noticing. Refs #3: the reporter checked ImageMagick but didn't say whether `xwininfo` is installed. Without it the crop silently does nothing; `rpm -q xwininfo` in dom0 tells.

With this change the scripts check the exit status of `xwininfo` and each `mogrify` call. On failure they show a notification and stop before `qvm-move-to-vm`. When the tools are installed, nothing changes.

Tested in a real Qubes OS 4.3.2 dom0 (Xfce, xfce4-screenshooter 1.11.1, xfwm4 4.18.0, xwininfo and ImageMagick <public-ip> from Fedora 41 added and removed with dnf) with a window of a test qube. The active-window script was started exactly like the README's Print shortcut (`xfce4-screenshooter -m -w -o .../send-screenshot-to-active-vm`); the chosen-vm script got a test PNG carrying a comment, and the qube was picked in its zenity list.

| dom0 packages | Before | After |
|---|---|---|
| `xwininfo` + ImageMagick | 379x160 image sent (border cropped), comment stripped | same |
| no `xwininfo` | 387x188 image sent with title bar "[qube] ..." and border, "Screenshot sent" | nothing sent, "Could not get window geometry, screenshot not sent" |
| no ImageMagick | 387x188 image with border sent; chosen-vm image sent with its comment | nothing sent, failure notification |

Before, without `xwininfo`, the qube receives the window with its title bar (the received file opened in the qube):

![before: received screenshot with title bar](<IMG_URL:out/B-no-xwininfo-stock-active-received-opened-in-qube.png>)

After, nothing is sent and dom0 says why:

![after: failure notification](<IMG_URL:out/B-no-xwininfo-patched-active-desktop.png>)

Whole-screen recording of the run without `xwininfo`, upstream then patched (the captions show the scripted steps; there are no mouse clicks):

<VIDEO:qubes-screenshooter-without-xwininfo-before-and-after-patch.webm>

### Traces

One run in a real Qubes OS 4.3.2 dom0 (`ss-run.sh` and `shot.sh` below). Raw log, whole-screen captures and received files: <PROOF_URL>

<details><summary>Environment and state A (xwininfo + ImageMagick installed): upstream and patched</summary>

````text
### environment
Sat Dec 12 12:11:50 PM UTC 2026
Qubes release 4.3.2 (R4.3)
xfce4-screenshooter-1.11.1-1.fc41.x86_64
xfwm4-4.18.0-4.fc41.x86_64
xfce4-notifyd-0.9.6-1.fc41.x86_64
zenity-4.0.5-1.fc41.x86_64
perl-interpreter-5.40.3-517.fc41.x86_64
GraphicsMagick-1.3.45-1.fc41.x86_64
package xwininfo is not installed
package ImageMagick is not installed
/usr/bin/ristretto

### state A: README dependencies installed (xwininfo + ImageMagick from Fedora 41)
Package           Arch   Version           Repository      Size
Installing:
 ImageMagick      x86_64 1:<public-ip>-1.fc41 k1a41       88.4 KiB
 xwininfo         x86_64 1.1.5-9.fc41      k1a41       54.9 KiB
Installing dependencies:
 ImageMagick-libs x86_64 1:<public-ip>-1.fc41 k1a41        9.1 MiB
 LibRaw           x86_64 0.21.4-1.fc41     k1a41        2.3 MiB
 graphviz-libs    x86_64 12.1.0-1.fc41     k1a41        1.2 MiB
 liblqr-1         x86_64 0.4.2-25.fc41     k1a41      101.2 KiB
 libzip           x86_64 1.11.4-1.fc41     k1a41      140.0 KiB
Installing weak dependencies:
 open-sans-fonts  noarch 1.10-22.fc41      k1a41        2.1 MiB

Transaction Summary:
 Installing:         8 packages

[ 1/10] Verify package files            100% | 500.0   B/s |   8.0   B |  00m00s
[ 2/10] Prepare transaction             100% |  21.0   B/s |   8.0   B |  00m00s
[ 3/10] Installing libzip-0:1.11.4-1.fc 100% |   6.3 MiB/s | 141.1 KiB |  00m00s
[ 4/10] Installing liblqr-1-0:0.4.2-25. 100% |   9.1 MiB/s | 102.6 KiB |  00m00s
[ 5/10] Installing graphviz-libs-0:12.1 100% |  75.5 MiB/s |   1.2 MiB |  00m00s
[ 6/10] Installing LibRaw-0:0.21.4-1.fc 100% | 155.7 MiB/s |   2.3 MiB |  00m00s
[ 7/10] Installing ImageMagick-libs-1:7 100% |  84.5 MiB/s |   9.2 MiB |  00m00s
[ 8/10] Installing ImageMagick-1:7.1.1. 100% |   7.0 MiB/s |  93.3 KiB |  00m00s
[ 9/10] Installing open-sans-fonts-0:1. 100% |  69.6 MiB/s |   2.1 MiB |  00m00s
[10/10] Installing xwininfo-0:1.1.5-9.f 100% | 100.7 KiB/s |  56.3 KiB |  00m01s
xwininfo-1.1.5-9.fc41.x86_64
ImageMagick-<public-ip>-1.fc41.x86_64

### A-all-installed / stock scripts (9b2b49a2188c)
mogrify: /usr/bin/mogrify   xwininfo: /usr/bin/xwininfo
active window:  0x5a001e5, 0x0 = _QUBES_VMNAME = "e2e-k1a-shot" WM_NAME = "K1A TEST WINDOW" 
client size (dom0 xwininfo, if present): 379x160
--- active-vm: xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-12_12-12-03.png (379x160), metadata marker present: no
  qube clipboard targets: TARGETS image/png 
  (stopped the qvm-run left waiting on the qube's xclip)
--- chosen-vm: /opt/qubes-screenshooter/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list
  stderr: (zenity:1016533): GLib-WARNING **: 12:12:28.145: ../glib/giounix.c:414Error while getting flags for FD: Bad file descriptor (9)
  received in qube: ~/QubesIncoming/dom0/region-A-all-installed-stock.png (120x80), metadata marker present: no
  (stopped the qvm-run left waiting on the qube's xclip)

### A-all-installed / patched scripts (de14453967dd)
mogrify: /usr/bin/mogrify   xwininfo: /usr/bin/xwininfo
active window:  0x5a001e5, 0x0 = _QUBES_VMNAME = "e2e-k1a-shot" WM_NAME = "K1A TEST WINDOW" 
client size (dom0 xwininfo, if present): 379x160
--- active-vm: xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-12_12-12-50.png (379x160), metadata marker present: no
  qube clipboard targets: TARGETS image/png 
  (stopped the qvm-run left waiting on the qube's xclip)
--- chosen-vm: /opt/qubes-screenshooter/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list
  stderr: (zenity:1020127): GLib-WARNING **: 12:13:14.118: ../glib/giounix.c:414Error while getting flags for FD: Bad file descriptor (9)
  received in qube: ~/QubesIncoming/dom0/region-A-all-installed-patched.png (120x80), metadata marker present: no
  (stopped the qvm-run left waiting on the qube's xclip)
````
</details>
<details><summary>State B (no xwininfo): upstream and patched</summary>

````text
### state B: xwininfo missing
Package   Arch   Version      Repository      Size
Removing:
 xwininfo x86_64 1.1.5-9.fc41 k1a41       54.9 KiB

Transaction Summary:
 Removing:           1 package

[1/2] Prepare transaction               100% |   4.0   B/s |   1.0   B |  00m00s
[2/2] Removing xwininfo-0:1.1.5-9.fc41. 100% |  30.0   B/s |   9.0   B |  00m00s

### B-no-xwininfo / stock scripts (9b2b49a2188c)
mogrify: /usr/bin/mogrify   xwininfo: absent
active window:  0x5a001e5, 0x0 = _QUBES_VMNAME = "e2e-k1a-shot" WM_NAME = "K1A TEST WINDOW" 
client size (dom0 xwininfo, if present): x
--- active-vm: xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm
  stderr: sh: line 1: xwininfo: command not found
  stderr: Use of uninitialized value $+{"x"} in string at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 25.
  stderr: Use of uninitialized value $+{"y"} in string at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 27.
  stderr: Use of uninitialized value $+{"w"} in string at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 29.
  stderr: Use of uninitialized value $+{"h"} in string at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 31.
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-12_12-13-36.png (387x188), metadata marker present: no
  qube clipboard targets: TARGETS image/png 
  (stopped the qvm-run left waiting on the qube's xclip)
--- chosen-vm: /opt/qubes-screenshooter/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list
  stderr: (zenity:1022846): GLib-WARNING **: 12:14:00.871: ../glib/giounix.c:414Error while getting flags for FD: Bad file descriptor (9)
  received in qube: ~/QubesIncoming/dom0/region-B-no-xwininfo-stock.png (120x80), metadata marker present: no
  (stopped the qvm-run left waiting on the qube's xclip)

### B-no-xwininfo / patched scripts (de14453967dd)
mogrify: /usr/bin/mogrify   xwininfo: absent
active window:  0x5a001e5, 0x0 = _QUBES_VMNAME = "e2e-k1a-shot" WM_NAME = "K1A TEST WINDOW" 
client size (dom0 xwininfo, if present): x
--- active-vm: xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm
  stderr: sh: line 1: xwininfo: command not found
  stderr: Could not get window geometry, screenshot not sent
  received in qube: nothing
  qube clipboard targets: TARGETS image/png 
--- chosen-vm: /opt/qubes-screenshooter/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list
  stderr: (zenity:1024686): GLib-WARNING **: 12:14:41.248: ../glib/giounix.c:414Error while getting flags for FD: Bad file descriptor (9)
  received in qube: ~/QubesIncoming/dom0/region-B-no-xwininfo-patched.png (120x80), metadata marker present: no
  (stopped the qvm-run left waiting on the qube's xclip)
````
</details>
<details><summary>State C (no ImageMagick): upstream and patched</summary>

````text
### state C: ImageMagick missing
Package   Arch   Version      Repository      Size
Installing:
 xwininfo x86_64 1.1.5-9.fc41 k1a41       54.9 KiB

Transaction Summary:
 Installing:         1 package

[1/3] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
[2/3] Prepare transaction               100% |   4.0   B/s |   1.0   B |  00m00s
[3/3] Installing xwininfo-0:1.1.5-9.fc4 100% | 140.8 KiB/s |  56.3 KiB |  00m00s
Package           Arch   Version           Repository      Size
Removing:
 ImageMagick      x86_64 1:<public-ip>-1.fc41 k1a41       88.4 KiB
Removing unused dependencies:
 ImageMagick-libs x86_64 1:<public-ip>-1.fc41 k1a41        9.1 MiB
 LibRaw           x86_64 0.21.4-1.fc41     k1a41        2.3 MiB
 graphviz-libs    x86_64 12.1.0-1.fc41     k1a41        1.2 MiB
 liblqr-1         x86_64 0.4.2-25.fc41     k1a41      101.2 KiB
 libzip           x86_64 1.11.4-1.fc41     k1a41      140.0 KiB
 open-sans-fonts  noarch 1.10-22.fc41      k1a41        2.1 MiB

Transaction Summary:
 Removing:           7 packages

[1/8] Prepare transaction               100% |  27.0   B/s |   7.0   B |  00m00s
[2/8] Removing ImageMagick-1:<public-ip>-1 100% |   1.2 KiB/s |  35.0   B |  00m00s
[3/8] Removing open-sans-fonts-0:1.10-2 100% | 714.0   B/s |  15.0   B |  00m00s
[4/8] Removing ImageMagick-libs-1:7.1.1 100% |   8.3 KiB/s | 545.0   B |  00m00s
[5/8] Removing graphviz-libs-0:12.1.0-1 100% |   1.0 KiB/s |  26.0   B |  00m00s
[6/8] Removing liblqr-1-0:0.4.2-25.fc41 100% | 692.0   B/s |   9.0   B |  00m00s
[7/8] Removing LibRaw-0:0.21.4-1.fc41.x 100% | 789.0   B/s |  15.0   B |  00m00s
[8/8] Removing libzip-0:1.11.4-1.fc41.x 100% |  17.0   B/s |   7.0   B |  00m00s
xwininfo-1.1.5-9.fc41.x86_64
package ImageMagick is not installed

### C-no-imagemagick / stock scripts (9b2b49a2188c)
mogrify: absent   xwininfo: /usr/bin/xwininfo
active window:  0x5a001e5, 0x0 = _QUBES_VMNAME = "e2e-k1a-shot" WM_NAME = "K1A TEST WINDOW" 
client size (dom0 xwininfo, if present): 379x160
--- active-vm: xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm
  stderr: Can't exec "mogrify": No such file or directory at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 34.
  stderr: Can't exec "mogrify": No such file or directory at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 37.
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-12_12-15-05.png (387x188), metadata marker present: no
  qube clipboard targets: TARGETS image/png 
  (stopped the qvm-run left waiting on the qube's xclip)
--- chosen-vm: /opt/qubes-screenshooter/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list
  stderr: (zenity:1027642): GLib-WARNING **: 12:15:31.276: ../glib/giounix.c:414Error while getting flags for FD: Bad file descriptor (9)
  stderr: Can't exec "mogrify": No such file or directory at /opt/qubes-screenshooter/send-screenshot-to-chosen-vm line 19.
  received in qube: ~/QubesIncoming/dom0/region-C-no-imagemagick-stock.png (120x80), metadata marker present: yes
  (stopped the qvm-run left waiting on the qube's xclip)

### C-no-imagemagick / patched scripts (de14453967dd)
mogrify: absent   xwininfo: /usr/bin/xwininfo
active window:  0x5a001e5, 0x0 = _QUBES_VMNAME = "e2e-k1a-shot" WM_NAME = "K1A TEST WINDOW" 
client size (dom0 xwininfo, if present): 379x160
--- active-vm: xfce4-screenshooter -m -w -o /opt/qubes-screenshooter/send-screenshot-to-active-vm
  stderr: Can't exec "mogrify": No such file or directory at /opt/qubes-screenshooter/send-screenshot-to-active-vm line 41.
  stderr: Could not strip window border, screenshot not sent
  received in qube: nothing
  qube clipboard targets: TARGETS image/png 
--- chosen-vm: /opt/qubes-screenshooter/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list
  stderr: (zenity:1030096): GLib-WARNING **: 12:16:14.860: ../glib/giounix.c:414Error while getting flags for FD: Bad file descriptor (9)
  stderr: Can't exec "mogrify": No such file or directory at /opt/qubes-screenshooter/send-screenshot-to-chosen-vm line 25.
  stderr: Could not strip EXIF info, screenshot not sent
  received in qube: nothing
video frames: 479
````
</details>
<details><summary>dom0 restored</summary>

````text
### restore dom0
[1/2] Prepare transaction               100% |   4.0   B/s |   1.0   B |  00m00s
[2/2] Removing xwininfo-0:1.1.5-9.fc41. 100% |  29.0   B/s |   9.0   B |  00m00s
rpm -qa: identical to the state at the start of this run
/opt: identical to the state before the test
````
</details>
<details><summary>Test scripts (ss-run.sh, shot.sh)</summary>

````bash
==> ss-run.sh <==
#!/bin/bash
# K1a end-to-end test of nil0x42/qubes-screenshooter in a real Qubes OS 4.3 dom0 (Xfce).
# Run as root under: flock /root/e2e/LOCK bash ss-run.sh
set -u
D=/root/e2e/K1a; SS=$D/ss; W=/var/tmp/k1a-ss; O=$W/out; Q=e2e-k1a-shot
DNF="dnf -y -q --disablerepo=* --repofrompath=k1a41,$D/repo41 --setopt=k1a41.gpgcheck=1"
ENV="XAUTHORITY=/run/lightdm/user/xauthority DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000 HOME=/home/user PATH=/usr/local/bin:/usr/bin:/bin"
say() { echo; echo "### $*"; }
rm -rf $W; mkdir -p $O; cp $SS/shot.sh $SS/../grab.sh $W/; chown -R user: $W
rpm -qa | sort > $SS/rpm-qa.before.txt
touch $W/events.log; chown user: $W/events.log
ev() { echo "$(date +%s.%N) $*" >> $W/events.log; }
test -e /opt/qubes-screenshooter && { echo "ERROR /opt/qubes-screenshooter exists"; exit 1; }
say environment
date -u; cat /etc/qubes-release; rpm -q xfce4-screenshooter xfwm4 xfce4-notifyd zenity perl-interpreter GraphicsMagick xwininfo ImageMagick
qvm-check -q $Q 2>/dev/null || { qvm-create -q --class AppVM --template e2e-k1a-tpl --label purple $Q; qvm-prefs $Q netvm ""; }
qvm-start -q --skip-if-running $Q
qvm-run -q -p $Q 'command -v ristretto'
runuser -u user -- env $ENV bash -c "nohup bash $W/grab.sh $W/frames >/dev/null 2>&1 &"
qvm-run -q $Q "xterm -T 'K1A TEST WINDOW' -geometry 60x12+250+200 -bg white -fg black -e sh -c 'echo screenshot test window; sleep 100000'" &
sleep 8
run_state() { # <state>
  for v in stock patched; do
    rm -rf /opt/qubes-screenshooter; mkdir -p /opt/qubes-screenshooter; cp $SS/$v/* /opt/qubes-screenshooter/
    ev "title: $1, $v scripts"
    say "$1 / $v scripts ($(sha256sum /opt/qubes-screenshooter/send-screenshot-to-active-vm | cut -c1-12))"
    echo "mogrify: $(command -v mogrify || echo absent)   xwininfo: $(command -v xwininfo || echo absent)"
    runuser -u user -- env $ENV bash $W/shot.sh "$1-$v"
  done
}
ev "title: dom0: dnf install xwininfo ImageMagick"; say "state A: README dependencies installed (xwininfo + ImageMagick from Fedora 41)"
$DNF install xwininfo ImageMagick || exit 1
rpm -q xwininfo ImageMagick
run_state A-all-installed
ev "title: dom0: dnf remove xwininfo"; say "state B: xwininfo missing"
dnf -y -q --disablerepo='*' remove xwininfo
run_state B-no-xwininfo
ev "title: dom0: dnf install xwininfo, dnf remove ImageMagick"; say "state C: ImageMagick missing"
$DNF install xwininfo || exit 1
dnf -y -q --disablerepo='*' remove ImageMagick
rpm -q xwininfo ImageMagick
run_state C-no-imagemagick
touch $W/frames/STOP; sleep 2; echo "video frames: $(ls $W/frames | grep -c png)"
say "restore dom0"
rm -rf /opt/qubes-screenshooter
dnf -y -q --disablerepo='*' remove xwininfo ImageMagick 2>&1 | tail -2
rpm -qa | sort > $SS/rpm-qa.after.txt
diff $SS/rpm-qa.before.txt $SS/rpm-qa.after.txt && echo "rpm -qa: identical to the state at the start of this run"
rm -rf $SS/out $SS/frames; cp -a $O $SS/out; cp -a $W/frames $SS/frames; cp $W/events.log $SS/events.log; rm -rf $W
ls /opt | diff $D/base/opt.ls - && echo "/opt: identical to the state before the test"
qvm-run -q $Q 'pkill xterm'

==> shot.sh <==
#!/bin/bash
# Runs as "user" in the dom0 X session. usage: shot.sh <tag>
# Takes the screenshots the way the README's shortcuts do and records what
# the target qube received.
T=$1; Q=e2e-k1a-shot; O=/var/tmp/k1a-ss/out; S=/opt/qubes-screenshooter
q() { qvm-run -q -p "$Q" "$1"; }
# timestamped log of every scripted input, used for the video overlay
ev() { echo "$(date +%s.%N) $*" >> /var/tmp/k1a-ss/events.log; }
fetch() { # copy whatever arrived in the qube to $O/$T-$1-received-*.png and describe it
  local n=0
  for f in $(q 'ls ~/QubesIncoming/dom0/ 2>/dev/null'); do
    n=$((n+1)); q "cat ~/QubesIncoming/dom0/$f" > "$O/$T-$1-received.png"
    echo "  received in qube: ~/QubesIncoming/dom0/$f ($(file -b "$O/$T-$1-received.png" | cut -d, -f2 | tr -d ' ')), metadata marker present: $(grep -aq secret-metadata-marker "$O/$T-$1-received.png" && echo yes || echo no)"
    # show the received file on the real screen, opened inside the qube
    ev "scripted: open the received file in the qube (ristretto)"
    qvm-run -q "$Q" "ristretto ~/QubesIncoming/dom0/$f" >/dev/null 2>&1 &
    sleep 4; timeout 10 gm import -window root "$O/$T-$1-received-opened-in-qube.png"
    q 'pkill -x ristretto' >/dev/null 2>&1; sleep 1
  done
  [ $n = 0 ] && echo "  received in qube: nothing"
  q 'rm -rf ~/QubesIncoming/dom0'
}
timeout 5 xfce4-screensaver-command --deactivate >/dev/null 2>&1
q 'rm -rf ~/QubesIncoming/dom0'
W=$(timeout 10 xdotool search --name 'K1A TEST WINDOW' | head -1)
ev "scripted focus: [$Q] K1A TEST WINDOW"; timeout 10 xdotool windowactivate --sync "$W"; timeout 5 xdotool windowraise "$W"; sleep 1
echo "active window: $(timeout 5 xprop -notype -root _NET_ACTIVE_WINDOW | cut -d'#' -f2) = $(timeout 5 xprop -id "$W" -notype _QUBES_VMNAME WM_NAME | tr '\n' ' ')"
echo "client size (dom0 xwininfo, if present): $(timeout 5 xwininfo -id "$W" 2>/dev/null | awk '/Width:/{w=$2}/Height:/{h=$2}END{print w"x"h}')"
echo "--- active-vm: xfce4-screenshooter -m -w -o $S/send-screenshot-to-active-vm"
# The script ends with "exec qvm-run ... xclip", which stays open while the
# qube's xclip owns the clipboard, so xfce4-screenshooter is not waited for.
ev "command (Print shortcut): xfce4-screenshooter -m -w -o send-screenshot-to-active-vm"
timeout 120 xfce4-screenshooter -m -w -o $S/send-screenshot-to-active-vm > "$O/$T-active.stderr" 2>&1 &
SP=$!
for i in $(seq 1 40); do
  [ -n "$(q 'ls ~/QubesIncoming/dom0/ 2>/dev/null')" ] && break
  kill -0 $SP 2>/dev/null || break
  sleep 0.5
done
sleep 1.5
timeout 10 gm import -window root "$O/$T-active-desktop.png"
sleep 2
sed 's/^/  stderr: /' "$O/$T-active.stderr"
fetch active
echo "  qube clipboard targets: $(q 'DISPLAY=:0 timeout 5 xclip -o -sel c -t TARGETS 2>&1 | tr "\n" " "')"
pkill -f "^/usr/bin/python3 /usr/bin/qvm-run -q -- $Q printf" && echo "  (stopped the qvm-run left waiting on the qube's xclip)"
wait $SP 2>/dev/null
sleep 9
echo "--- chosen-vm: $S/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list"
gm convert -size 120x80 xc:blue -comment secret-metadata-marker "$O/region-$T.png"
( sleep 3; Z=$(timeout 10 xdotool search --sync --name 'Screenshot to VM' | head -1); ev "scripted focus: zenity list"; timeout 5 xdotool windowactivate --sync "$Z"; ev "typed: $Q"; timeout 5 xdotool type --delay 50 "$Q"; sleep 0.5; ev "keys: Return"; timeout 5 xdotool key Return ) &
ev "command (as Ctrl+Print would run it): send-screenshot-to-chosen-vm <test image>"
timeout 120 $S/send-screenshot-to-chosen-vm "$O/region-$T.png" > "$O/$T-chosen.stderr" 2>&1 &
SP=$!
for i in $(seq 1 60); do
  [ -n "$(q 'ls ~/QubesIncoming/dom0/ 2>/dev/null')" ] && break
  kill -0 $SP 2>/dev/null || break
  sleep 0.5
done
sleep 1.5
timeout 10 gm import -window root "$O/$T-chosen-desktop.png"
sleep 2
wait %1 2>/dev/null
grep -v -E "dconf|^$|please wait" "$O/$T-chosen.stderr" | sed 's/^/  stderr: /'
fetch chosen
pkill -f "^/usr/bin/python3 /usr/bin/qvm-run -q -- $Q printf" && echo "  (stopped the qvm-run left waiting on the qube's xclip)"
wait $SP 2>/dev/null
rm -f "$O/region-$T.png"
sleep 9
````
</details>
<details><summary>Supporting: same cases under Xvfb with real xfwm4 in a Fedora 41 container</summary>

````text
==> post-fix-missing.log <==
mode=missing mogrify=absent xfce4-screenshooter-1.11.1-1.fc41.x86_64 xfwm4-4.18.0-5.fc41.x86_64 
_NET_ACTIVE_WINDOW: _NET_ACTIVE_WINDOW: window id # 0x40000c, 0x0
client window size: 379x134
Can't exec "mogrify": No such file or directory at /s/send-screenshot-to-active-vm line 41.
Could not strip window border, screenshot not sent
active-vm: nothing sent; notify: notify-send|Qubes Screenshot|Could not strip window border, screenshot not sent|
active-vm: PASS (failed closed)
chosen-vm stderr: Can't exec "mogrify": No such file or directory at /s/send-screenshot-to-chosen-vm line 25.
chosen-vm stderr: Could not strip EXIF info, screenshot not sent
chosen-vm: nothing sent; notify: notify-send|Qubes Screenshot|Could not strip EXIF info, screenshot not sent|
chosen-vm: PASS (failed closed)
RESULT mode=missing: PASS

==> post-fix-noxwininfo.log <==
mode=noxwininfo mogrify=/usr/bin/mogrify xfce4-screenshooter-1.11.1-1.fc41.x86_64 xfwm4-4.18.0-5.fc41.x86_64 
_NET_ACTIVE_WINDOW: _NET_ACTIVE_WINDOW: window id # 0x40000c, 0x0
client window size: 379x134
sh: line 1: xwininfo: command not found
Could not get window geometry, screenshot not sent
active-vm: nothing sent; notify: notify-send|Qubes Screenshot|Could not get window geometry, screenshot not sent|
active-vm: PASS (failed closed)
chosen-vm: PASS (metadata stripped)
RESULT mode=noxwininfo: PASS

==> post-fix-real.log <==
mode=real mogrify=/usr/bin/mogrify xfce4-screenshooter-1.11.1-1.fc41.x86_64 xfwm4-4.18.0-5.fc41.x86_64 
_NET_ACTIVE_WINDOW: _NET_ACTIVE_WINDOW: window id # 0x40000c, 0x0
client window size: 379x134
active-vm: sent 379x134 to qube
active-vm: PASS (border stripped)
chosen-vm: PASS (metadata stripped)
RESULT mode=real: PASS

==> pre-fix-missing.log <==
mode=missing mogrify=absent xfce4-screenshooter-1.11.1-1.fc41.x86_64 xfwm4-4.18.0-5.fc41.x86_64 
_NET_ACTIVE_WINDOW: _NET_ACTIVE_WINDOW: window id # 0x40000c, 0x0
client window size: 379x134
Can't exec "mogrify": No such file or directory at /s/send-screenshot-to-active-vm line 34.
Can't exec "mogrify": No such file or directory at /s/send-screenshot-to-active-vm line 37.
active-vm: sent 389x168 to qube
active-vm: FAIL (sent with window border, title bar shows '[work]')
chosen-vm stderr: Can't exec "mogrify": No such file or directory at /s/send-screenshot-to-chosen-vm line 19.
chosen-vm: FAIL (sent with metadata)
RESULT mode=missing: FAIL

==> pre-fix-noxwininfo.log <==
mode=noxwininfo mogrify=/usr/bin/mogrify xfce4-screenshooter-1.11.1-1.fc41.x86_64 xfwm4-4.18.0-5.fc41.x86_64 
_NET_ACTIVE_WINDOW: _NET_ACTIVE_WINDOW: window id # 0x40000c, 0x0
client window size: 379x134
sh: line 1: xwininfo: command not found
Use of uninitialized value $+{"x"} in string at /s/send-screenshot-to-active-vm line 25.
Use of uninitialized value $+{"y"} in string at /s/send-screenshot-to-active-vm line 27.
Use of uninitialized value $+{"w"} in string at /s/send-screenshot-to-active-vm line 29.
Use of uninitialized value $+{"h"} in string at /s/send-screenshot-to-active-vm line 31.
active-vm: sent 389x168 to qube
active-vm: FAIL (sent with window border, title bar shows '[work]')
chosen-vm: PASS (metadata stripped)
RESULT mode=noxwininfo: FAIL

==> pre-fix-real.log <==
mode=real mogrify=/usr/bin/mogrify xfce4-screenshooter-1.11.1-1.fc41.x86_64 xfwm4-4.18.0-5.fc41.x86_64 
_NET_ACTIVE_WINDOW: _NET_ACTIVE_WINDOW: window id # 0x40000c, 0x0
client window size: 379x134
active-vm: sent 379x134 to qube
active-vm: PASS (border stripped)
chosen-vm: PASS (metadata stripped)
RESULT mode=real: PASS
````
</details>

Written with AI assistance.
