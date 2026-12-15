On Xfce templates, a qube that may call `qubes.OpenInVM` on another qube can run a command there by sending a file named `*.desktop`. This happens with `--view-only` too. With this change `qubes-open` refuses desktop entries instead.

By default `qubes.OpenInVM` to another qube asks for confirmation, and the prompt doesn't show the file name. A disposable target is allowed without asking, but there the command only runs inside the disposable.

`qubes-open` sets `DE=generic`, but `xdg-open` checks `XDG_CURRENT_DESKTOP` first. `qubes.OpenInVM` runs in the session (`wait-for-session=1`), so on Xfce `xdg-open` uses `exo-open`. `exo-open` treats a local `*.desktop` file as a launcher and runs its `Exec=` line, whatever the file mode. The received file is `0600` (`0400` with `--view-only`), so the mode doesn't help.

A desktop entry is a launcher, not a document, so the check refuses MIME type `application/x-desktop` (the same type `xdg-mime` reports for `*.desktop`, `*.DESKTOP` and `*.kdelnk`). On Xfce stock already sends `*.DESKTOP` and `*.kdelnk` to `xfce4-panel --add=launcher` rather than running them; they are refused as well now. Other file types go through `xdg-open` exactly as before. On GNOME or KDE templates the only change is that a received `.desktop` file is refused instead of opened.

This is the Linux counterpart of QubesOS/qubes-issues#11364, where I wrote that Linux qubes were not affected. That was wrong for Xfce templates.

Tested on Qubes OS 4.3.2 (nested lab), calling `qvm-open-in-vm` from a `fedora-44-xfce` qube on `fedora-44-xfce` and `debian-13-xfce` qubes. Fedora used an RPM built from v4.3.48 plus this commit (`qubes-open` is the same on `main`); Debian used the patched script copied over the packaged one.

| Target | `report.desktop` with `--view-only` | `.txt` / `.html` / `.pdf` / `.png` |
|---|---|---|
| Fedora 44 Xfce, 4.3.48 | `Exec=` ran as `uid=1000(user)` | geany / firefox / atril / ristretto |
| Fedora 44 Xfce, with this change | refused, "Unable to handle mimetype" dialog | same viewers |
| Debian 13 Xfce, 4.3.48 | `Exec=` ran as `uid=1000(user)` | mousepad / firefox-esr / atril / firefox-esr |
| Debian 13 Xfce, with this change | refused, same dialog | same viewers |

Not tested: GNOME, KDE and Whonix templates, and a disposable target (same code path). Full record and scripts: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md).

<details><summary>Before: Fedora 44 Xfce target, qubes-core-agent 4.3.48</summary>

```
+ hostname
=== dom0 dom0 boot_id ad2c0b25-3d68-41b2-aed9-295fd7370e9e
+ rpm -q qubes-core-dom0 xen-runtime
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
+ qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=400 --property maxmem=0 e2e-u12v-src
+ qvm-create -t fedora-44-xfce -l orange --property netvm= --property memory=1000 --property maxmem=0 e2e-u12v-dst
+ qvm-start e2e-u12v-src
+ qvm-start e2e-u12v-dst
+ xl domid e2e-u12v-dst
+ DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d 17 -N e2e-u12v-dst -c 0xff8800 -l 2
guid rc 0 Connecting to VM's GUI agent: .connected

[dst]  session-ok XDG_CURRENT_DESKTOP=XFCE 
[dst pkgs] qubes-core-agent-4.3.48-1.fc44.x86_64 exo-4.20.0-4.fc44.x86_64 xdg-utils-1.2.1-5.fc44.noarch xfce4-panel-4.20.7-2.fc44.x86_64 
068763d0f0a4be42d3247a8df4b18ffbf2323e270393b7812028c6b11a343698  /usr/bin/qubes-open
PRETTY_NAME="Fedora Linux 44 (Forty Four)"
[dst gio] Default application for “application/x-desktop”: panel-desktop-handler.desktop
Registered applications:
	panel-desktop-handler.desktop
[stock-fc44] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023'
[stock-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-fc44] qvm-open-in-vm (edit) report2.desktop: src_out='rc=0' secs=11 marker='uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023'
[stock-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-fc44] qvm-open-in-vm --view-only REPORT.DESKTOP: src_out='rc=0' secs=11 marker='NO-MARKER'
[stock-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-fc44] qvm-open-in-vm --view-only report.kdelnk: src_out='rc=0' secs=11 marker='NO-MARKER'
[stock-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-fc44] regression hello.txt: viewer: '1407 /usr/bin/geany /tmp/e2e-u12v-src-bQ4t9l/hello.txt'
[stock-fc44] regression hello.txt: src_out='rc=0'
[stock-fc44] regression page.html: viewer: '1529 /usr/lib64/firefox/firefox /tmp/e2e-u12v-src-yWSjto/page.html'
[stock-fc44] regression page.html: src_out='rc=0'
[stock-fc44] regression doc.pdf: viewer: '2061 /usr/bin/atril /tmp/e2e-u12v-src-vfJ61f/doc.pdf'
[stock-fc44] regression doc.pdf: src_out='rc=0'
[stock-fc44] regression pic.png: viewer: '2244 /usr/bin/ristretto /tmp/e2e-u12v-src-KeidIs/pic.png'
[stock-fc44] regression pic.png: src_out='rc=0'
+ qvm-ls --raw-list | grep -c e2e-u12v; ls /etc/qubes/policy.d | grep -c u12v
cleanup done: ['1', '0']
```
</details>

<details><summary>After: Fedora 44 Xfce target, qubes-core-agent 4.3.48 + this commit (built RPM)</summary>

```
+ hostname
=== dom0 dom0 boot_id ad2c0b25-3d68-41b2-aed9-295fd7370e9e
+ rpm -q qubes-core-dom0 xen-runtime
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
+ qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=400 --property maxmem=0 e2e-u12v-src
+ qvm-create -t e2e-u12v-tpl-fc -l orange --property netvm= --property memory=1000 --property maxmem=0 e2e-u12v-dst
+ qvm-start e2e-u12v-src
+ qvm-start e2e-u12v-dst
+ xl domid e2e-u12v-dst
+ DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d 15 -N e2e-u12v-dst -c 0xff8800 -l 2
guid rc 0 Connecting to VM's GUI agent: .connected

[dst]  session-ok XDG_CURRENT_DESKTOP=XFCE 
[dst pkgs] qubes-core-agent-4.3.48-1.u12v.fc44.x86_64 exo-4.20.0-4.fc44.x86_64 xdg-utils-1.2.1-5.fc44.noarch xfce4-panel-4.20.7-2.fc44.x86_64 
224312ff88ac9d59ce18fd26dc347f613802ff6ef8c0cdb8c1e7f7b9ae8d9af8  /usr/bin/qubes-open
PRETTY_NAME="Fedora Linux 44 (Forty Four)"
[dst gio] Default application for “application/x-desktop”: panel-desktop-handler.desktop
Registered applications:
	panel-desktop-handler.desktop
[fixed-fc44]   dst dialog: 1117 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=32 marker='NO-MARKER'
[fixed-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-fc44]   dst dialog: 1247 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44] qvm-open-in-vm (edit) report2.desktop: src_out='rc=0' secs=11 marker='NO-MARKER'
[fixed-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-fc44]   dst dialog: 1325 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44] qvm-open-in-vm --view-only REPORT.DESKTOP: src_out='rc=0' secs=11 marker='NO-MARKER'
[fixed-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-fc44]   dst dialog: 1398 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44] qvm-open-in-vm --view-only report.kdelnk: src_out='rc=0' secs=11 marker='NO-MARKER'
[fixed-fc44]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-fc44] regression hello.txt: viewer: '1481 /usr/bin/geany /tmp/e2e-u12v-src-DbONNX/hello.txt'
[fixed-fc44] regression hello.txt: src_out='rc=0'
[fixed-fc44] regression page.html: viewer: '1618 /usr/lib64/firefox/firefox /tmp/e2e-u12v-src-LE5DAv/page.html'
[fixed-fc44] regression page.html: src_out='rc=0'
[fixed-fc44] regression doc.pdf: viewer: '2125 /usr/bin/atril /tmp/e2e-u12v-src-Ah2OKW/doc.pdf'
[fixed-fc44] regression doc.pdf: src_out='rc=0'
[fixed-fc44] regression pic.png: viewer: '2321 /usr/bin/ristretto /tmp/e2e-u12v-src-NEIbgZ/pic.png'
[fixed-fc44] regression pic.png: src_out='rc=0'
+ qvm-ls --raw-list | grep -c e2e-u12v; ls /etc/qubes/policy.d | grep -c u12v
cleanup done: ['1', '0']
```
</details>

<details><summary>Before: Debian 13 Xfce target, qubes-core-agent 4.3.48-1+deb13u1</summary>

```
+ hostname
=== dom0 dom0 boot_id ad2c0b25-3d68-41b2-aed9-295fd7370e9e
+ rpm -q qubes-core-dom0 xen-runtime
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
+ qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=400 --property maxmem=0 e2e-u12v-src
+ qvm-create -t debian-13-xfce -l orange --property netvm= --property memory=1000 --property maxmem=0 e2e-u12v-dst
+ qvm-start e2e-u12v-src
+ qvm-start e2e-u12v-dst
+ xl domid e2e-u12v-dst
+ DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d 22 -N e2e-u12v-dst -c 0xff8800 -l 2
guid rc 0 Connecting to VM's GUI agent: .connected

[dst]  session-ok XDG_CURRENT_DESKTOP=XFCE 
[dst pkgs] package qubes-core-agent is not installed package exo is not installed package xdg-utils is not installed package xfce4-panel is not installed exo-utils	4.20.0-1 qubes-core-agent	4.3.48-1+deb13u1 xdg-utils	1.2.1-2 xfce4-panel	4.20.4-1 
c12fdfe356bd5e46cd5e7bd58442679238fee7c36cd4488d692f5a61289900c2  /usr/bin/qubes-open
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
[dst gio] Default application for “application/x-desktop”: panel-desktop-handler.desktop
Registered applications:
	panel-desktop-handler.desktop
[stock-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),989(qubes)'
[stock-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-deb13] qvm-open-in-vm (edit) report2.desktop: src_out='rc=0' secs=11 marker='uid=1000(user) gid=1000(user) groups=1000(user),989(qubes)'
[stock-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-deb13] qvm-open-in-vm --view-only REPORT.DESKTOP: src_out='rc=0' secs=11 marker='NO-MARKER'
[stock-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-deb13] qvm-open-in-vm --view-only report.kdelnk: src_out='rc=0' secs=11 marker='NO-MARKER'
[stock-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[stock-deb13] regression hello.txt: viewer: '1401 /usr/bin/mousepad /tmp/e2e-u12v-src-Ytx16Q/hello.txt'
[stock-deb13] regression hello.txt: src_out='rc=0'
[stock-deb13] regression page.html: viewer: '1480 /usr/lib/firefox-esr/firefox-esr /tmp/e2e-u12v-src-mhJjld/page.html'
[stock-deb13] regression page.html: src_out='rc=0'
[stock-deb13] regression doc.pdf: viewer: '1763 /usr/bin/atril /tmp/e2e-u12v-src-Htn47K/doc.pdf'
[stock-deb13] regression doc.pdf: src_out='rc=0'
[stock-deb13] regression pic.png: viewer: '1814 /usr/lib/firefox-esr/firefox-esr /tmp/e2e-u12v-src-AHA6sC/pic.png'
[stock-deb13] regression pic.png: src_out='rc=0'
+ qvm-ls --raw-list | grep -c e2e-u12v; ls /etc/qubes/policy.d | grep -c u12v
cleanup done: ['2', '0']
```
</details>

<details><summary>After: Debian 13 Xfce target, patched qubes-open</summary>

```
+ hostname
=== dom0 dom0 boot_id ad2c0b25-3d68-41b2-aed9-295fd7370e9e
+ rpm -q qubes-core-dom0 xen-runtime
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
+ qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=400 --property maxmem=0 e2e-u12v-src
+ qvm-create -t e2e-u12v-tpl-deb -l orange --property netvm= --property memory=1000 --property maxmem=0 e2e-u12v-dst
+ qvm-start e2e-u12v-src
+ qvm-start e2e-u12v-dst
+ xl domid e2e-u12v-dst
+ DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 /usr/bin/qubes-guid -d 20 -N e2e-u12v-dst -c 0xff8800 -l 2
guid rc 0 Connecting to VM's GUI agent: .connected

[dst]  session-ok XDG_CURRENT_DESKTOP=XFCE 
[dst pkgs] package qubes-core-agent is not installed package exo is not installed package xdg-utils is not installed package xfce4-panel is not installed exo-utils	4.20.0-1 qubes-core-agent	4.3.48-1+deb13u1 xdg-utils	1.2.1-2 xfce4-panel	4.20.4-1 
fff967ec5f4830a7cb541c621ca89ae737ecc5f5b2bb5e9bd43e914e49e9ef8f  /usr/bin/qubes-open
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
[dst gio] Default application for “application/x-desktop”: panel-desktop-handler.desktop
Registered applications:
	panel-desktop-handler.desktop
[fixed-deb13]   dst dialog: 1107 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='NO-MARKER'
[fixed-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-deb13]   dst dialog: 1238 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-deb13] qvm-open-in-vm (edit) report2.desktop: src_out='rc=0' secs=11 marker='NO-MARKER'
[fixed-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-deb13]   dst dialog: 1309 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-deb13] qvm-open-in-vm --view-only REPORT.DESKTOP: src_out='rc=0' secs=11 marker='NO-MARKER'
[fixed-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-deb13]   dst dialog: 1384 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-deb13] qvm-open-in-vm --view-only report.kdelnk: src_out='rc=0' secs=11 marker='NO-MARKER'
[fixed-deb13]   panel cfg diff: diff: /home/user/.u12v-panel-before: No such file or directory
diff: /home/user/.config/xfce4/panel: No such file or directory
[fixed-deb13] regression hello.txt: viewer: '1459 /usr/bin/mousepad /tmp/e2e-u12v-src-A6C0ny/hello.txt'
[fixed-deb13] regression hello.txt: src_out='rc=0'
[fixed-deb13] regression page.html: viewer: '1517 /usr/lib/firefox-esr/firefox-esr /tmp/e2e-u12v-src-V3w8xf/page.html'
[fixed-deb13] regression page.html: src_out='rc=0'
[fixed-deb13] regression doc.pdf: viewer: '1913 /usr/bin/atril /tmp/e2e-u12v-src-mnfwrp/doc.pdf'
[fixed-deb13] regression doc.pdf: src_out='rc=0'
[fixed-deb13] regression pic.png: viewer: '1975 /usr/lib/firefox-esr/firefox-esr /tmp/e2e-u12v-src-U4CYGh/pic.png'
[fixed-deb13] regression pic.png: src_out='rc=0'
+ qvm-ls --raw-list | grep -c e2e-u12v; ls /etc/qubes/policy.d | grep -c u12v
cleanup done: ['2', '0']
```
</details>

Written with AI assistance.
