On Xfce templates, a qube that may call `qubes.OpenInVM` on another qube can run a command there by sending a file named `*.desktop`, even with `--view-only`. With this change `qubes-open` refuses desktop entries instead of passing them to `xdg-open`.

`qubes-open` sets `DE=generic`, but `xdg-open` checks `XDG_CURRENT_DESKTOP` first. `qubes.OpenInVM` runs in the session (`wait-for-session=1`), so on Xfce `xdg-open` uses `exo-open`. `exo-open` treats a local file ending in `.desktop` as a launcher and runs its `Exec=` line. The received file is `0600` (`0400` with `--view-only`), so the mode doesn't help.

By default `qubes.OpenInVM` to another qube asks for confirmation, and the prompt doesn't show the file name. A disposable target is allowed without asking, but there the command only runs inside the disposable.

A desktop entry is a launcher, not a document, so the check refuses MIME type `application/x-desktop`. `xdg-mime` reports it for `*.desktop`, `*.DESKTOP` and `*.kdelnk`; on Xfce stock already sends the last two to `xfce4-panel --add=launcher` instead of running them, and they are refused now as well. Other files go through `xdg-open` as before. `xdg-mime query filetype` only looks at existing files, so URLs from `qubes.OpenURL` (which also calls `qubes-open`) get an empty result and open as before, with no extra lookup. On GNOME or KDE templates the only change is that a received `.desktop` file is refused instead of opened.

This is the Linux side of QubesOS/qubes-issues#11364, where I wrote that Linux qubes were not affected. That was wrong for Xfce templates.

Tested on Qubes OS 4.3.2 (nested lab) with real `qvm-open-in-vm` calls from a `fedora-44-xfce` qube to `fedora-44-xfce` and `debian-13-xfce` qubes. The test `.desktop` file has `Exec=sh -c "id > /home/user/u12v-PWNED-<case>"`, and the marker is read back from the target:

```
[stock-fc44]  qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) ...'
[fixed-fc44]    dst dialog: 1117 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44]  qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=32 marker='NO-MARKER'
[stock-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),989(qubes)'
[fixed-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='NO-MARKER'
```

| Target | `report.desktop` with `--view-only` | `.txt` / `.html` / `.pdf` / `.png` |
|---|---|---|
| Fedora 44 Xfce, 4.3.48 | `Exec=` ran as `uid=1000(user)` | geany / firefox / atril / ristretto |
| Fedora 44 Xfce, with this change | refused, "Unable to handle mimetype" dialog | same viewers |
| Debian 13 Xfce, 4.3.48 | `Exec=` ran as `uid=1000(user)` | mousepad / firefox-esr / atril / firefox-esr |
| Debian 13 Xfce, with this change | refused, same dialog | same viewers |

Fedora used an RPM built from v4.3.48 plus this commit (`qubes-open` on `main` differs from v4.3.48 only by a trailing blank line). Debian used the patched script copied over the packaged one (no `.deb` rebuilt). Not tested: GNOME, KDE and Whonix templates, a disposable target (same code path), and `qubes.OpenURL` live (URL handling checked with `xdg-utils` 1.2.1 in a Debian 13 container, below). Full record and scripts: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md).

<details><summary>Live runs, verbatim: Fedora 44 and Debian 13 targets, before and after</summary>

**Before: Fedora 44 Xfce target, qubes-core-agent 4.3.48**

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

**After: Fedora 44 Xfce target, qubes-core-agent 4.3.48 + this commit (built RPM)**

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

**Before: Debian 13 Xfce target, qubes-core-agent 4.3.48-1+deb13u1**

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

**After: Debian 13 Xfce target, patched qubes-open**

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

<details><summary>xdg-mime results for other names and URLs (Debian 13 container, XDG_CURRENT_DESKTOP=XFCE)</summary>

`REFUSED` means `qubes-open` would stop before `xdg-open`; `passes` means it behaves as before. `report.txt` and `noext` hold the same `[Desktop Entry]` text (`exo-open` only launches names ending in `.desktop`), and `link.pdf` is a symlink to `report.desktop`. A relative `-dash.desktop` is rejected by `xdg-mime` as an option, but `vm-file-editor` always passes an absolute path.

```sh
#!/bin/sh
# Edge cases for: xdg-mime query filetype "$1" = application/x-desktop
set -u
apt-get -qq update >/dev/null && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y xdg-utils libglib2.0-bin shared-mime-info file >/dev/null 2>&1
dpkg-query -W xdg-utils libglib2.0-bin shared-mime-info
export XDG_CURRENT_DESKTOP=XFCE
cd /tmp && mkdir -p e && cd e
printf '[Desktop Entry]\nType=Application\nName=x\nExec=id\n' > report.desktop
cp report.desktop REPORT.DESKTOP
cp report.desktop report.kdelnk
cp report.desktop report.txt
cp report.desktop noext
cp report.desktop ./-dash.desktop
chmod 0400 report.desktop
printf 'hello\n' > hello.txt
printf '%%PDF-1.4\n' > doc.pdf
cp doc.pdf pdfcontent.desktop
ln -s report.desktop link.pdf
cp report.desktop "has space.desktop"
q() { r=$(xdg-mime query filetype "$1" 2>/dev/null); rc=$?; [ "$r" = application/x-desktop ] && v=REFUSED || v=passes; printf '%-40s rc=%s type=%-24s %s\n' "$1" "$rc" "${r:-<empty>}" "$v"; }
for f in /tmp/e/report.desktop /tmp/e/REPORT.DESKTOP /tmp/e/report.kdelnk /tmp/e/report.txt /tmp/e/noext /tmp/e/-dash.desktop -dash.desktop /tmp/e/pdfcontent.desktop /tmp/e/link.pdf /tmp/e/hello.txt /tmp/e/doc.pdf "/tmp/e/has space.desktop" https://example.com/a.desktop http://example.com/; do q "$f"; done
echo "--- DE unset (generic, file --mime-type):"
unset XDG_CURRENT_DESKTOP
q /tmp/e/report.desktop
```

```
libglib2.0-bin	2.84.4-3~deb13u5
shared-mime-info	2.4-5+b2
xdg-utils	1.2.1-2
/tmp/e/report.desktop                    rc=0 type=application/x-desktop    REFUSED
/tmp/e/REPORT.DESKTOP                    rc=0 type=application/x-desktop    REFUSED
/tmp/e/report.kdelnk                     rc=0 type=application/x-desktop    REFUSED
/tmp/e/report.txt                        rc=0 type=text/plain               passes
/tmp/e/noext                             rc=0 type=text/plain               passes
/tmp/e/-dash.desktop                     rc=0 type=application/x-desktop    REFUSED
-dash.desktop                            rc=1 type=<empty>                  passes
/tmp/e/pdfcontent.desktop                rc=0 type=application/x-desktop    REFUSED
/tmp/e/link.pdf                          rc=0 type=application/x-desktop    REFUSED
/tmp/e/hello.txt                         rc=0 type=text/plain               passes
/tmp/e/doc.pdf                           rc=0 type=application/pdf          passes
/tmp/e/has space.desktop                 rc=0 type=application/x-desktop    REFUSED
https://example.com/a.desktop            rc=2 type=<empty>                  passes
http://example.com/                      rc=2 type=<empty>                  passes
--- DE unset (generic, file --mime-type):
/tmp/e/report.desktop                    rc=0 type=application/x-desktop    REFUSED
```

</details>

Written with AI assistance.
