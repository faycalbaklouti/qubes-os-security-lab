Title: Don't send the screenshot if border or EXIF stripping fails [bug:low]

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

![before: received screenshot with title bar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/94b5a931f01d64176059886f718041956f58c39c/proofs/nil0x42__qubes-screenshooter__unstripped-send/out/B-no-xwininfo-stock-active-received-opened-in-qube.png)

After, nothing is sent and dom0 says why:

![after: failure notification](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/94b5a931f01d64176059886f718041956f58c39c/proofs/nil0x42__qubes-screenshooter__unstripped-send/out/B-no-xwininfo-patched-active-desktop.png)

Full log, test scripts, every whole-screen capture and received file, two screen recordings, a dom0 restore check and an Xvfb run of the same cases: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/94b5a931f01d64176059886f718041956f58c39c/proofs/nil0x42__qubes-screenshooter__unstripped-send/README.md)

<details><summary>No xwininfo: upstream, then this branch</summary>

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
<details><summary>No ImageMagick: upstream, then this branch</summary>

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
<details><summary>Normal case, xwininfo and ImageMagick installed: upstream, then this branch</summary>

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

Written with AI assistance.
