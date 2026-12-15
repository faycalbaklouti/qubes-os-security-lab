Title: gui-daemon: zero-initialize map_info sent on MapNotify [bug:low]

When a qube's window is mapped in dom0 through the MapNotify path (a docked tray icon, for example), `process_xevent_mapnotify()` sends the qube a `MSG_MAP` whose `transient_for` field was never set. The qube gets 4 bytes of uninitialized `qubes-guid` stack each time.

The fix is a `= { 0 }` initializer, as in the QubesDB header fix (QubesOS/qubes-core-qubesdb#86).

Tested on a bare-metal Qubes OS 4.3 system (qubes-gui-daemon 4.3.20, Xen 4.19.6, real X display). A qube showed a tray icon 5 times per run while its GUI agent logged the bytes it received from dom0 (an LD_PRELOAD wrapper around `libvchan_read`). The test binaries were built from `main` and from this branch with the project Makefile in a Fedora 41 container. They ran with the exact arguments the stock daemon had. Full record: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be2b217d16c8034e13092e296e7d5425d28f157d/proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md).

| `qubes-guid` | `transient_for` in the 5 `MSG_MAP` messages |
|---|---|
| built from `main` | `0xbcb79b5a` (all 5) |
| built from this branch | 0 (all 5) |
| installed 4.3.20 package | 0 (all 5, two runs) |

The installed package's machine code has the same uninitialized slot; it just held 0 in these runs. In every run the tray icon was docked and a normal application window opened. Not checked: what the 4 bytes can contain in general. The commit cherry-picks cleanly to `release4.3` and adds no merge conflict with any open gui-daemon PR, including #193, which touches the same function.

<details><summary>Environment</summary>

```

### environment
host boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9
qubes-gui-daemon-4.3.20-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xfce4-panel-4.18.6-2.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
Sat Dec 12 03:27:15 PM UTC 2026
dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04  /usr/bin/qubes-guid
13364ab047992e93d7698290992db21cd78d5dbc4e31be66d3dd303c24f10d19  qubes-guid.main
123fcf48c46576cf9c21a0a78bacd2dfeb3e89c2d589016c5a41c04005111b24  qubes-guid.fix
7ebbee63f408441f4a37c17d7e96a86220795bf30c306388cec8c13117b5368a  vchanlog.so
desktop user user, DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority
$ python3 start_gui.py e2e-l1b-gui   (as user; qvm-start-daemon's start_gui())
app.local_name was '<host name>'
stock qubes-guid pid 115527: /usr/bin/qubes-guid -N e2e-l1b-gui -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -q -C /var/run/qubes/guid-conf.148 -d 148 
$ xset q | grep -A2 'Screen Saver\|DPMS'
Screen Saver:
  prefer blanking:  no    allow exposures:  no
  timeout:  0    cycle:  300
--
  DPMS is Disabled
xfce4-screensaver not running
qubes-gui-agent-4.3.21-1.fc44.x86_64
```

</details>

<details><summary>Before: qubes-guid built from main (live run)</summary>

```
### run: main (/tmp/e2e-l1b/qubes-guid.main)
$ /tmp/e2e-l1b/qubes-guid.main -N e2e-l1b-gui -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -q -C /var/run/qubes/guid-conf.148 -d 148    (as user)
119782 /tmp/e2e-l1b/qubes-guid.main -N e2e-l1b-gui -c 0xf57900 -i /usr/share/ico
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 1 of 5)
saved /tmp/e2e-l1b/shot-main-tray.png 1024x768
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 2 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 3 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 4 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 5 of 5)
regression: open a normal window
$ xdotool search --name l1b-regression-window getwindowname
l1b-regression-window
saved /tmp/e2e-l1b/shot-main-window.png 1024x768
$ python3 parse_msg_map.py rx-main.bin
handshake bytes skipped: 20
44 messages, bytes 20..896 parsed of 896
MSG_MAP window=0xa00003 transient_for=0xbcb79b5a override_redirect=0
MSG_MAP window=0xa00003 transient_for=0xbcb79b5a override_redirect=0
MSG_MAP window=0xa00003 transient_for=0xbcb79b5a override_redirect=0
MSG_MAP window=0xa00003 transient_for=0xbcb79b5a override_redirect=0
MSG_MAP window=0xa00003 transient_for=0xbcb79b5a override_redirect=0
MSG_MAP with nonzero transient_for: 5 of 5
```

</details>

<details><summary>After: qubes-guid built from this branch (live run)</summary>

```
### run: fix (/tmp/e2e-l1b/qubes-guid.fix)
$ /tmp/e2e-l1b/qubes-guid.fix -N e2e-l1b-gui -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -q -C /var/run/qubes/guid-conf.148 -d 148    (as user)
118254 /tmp/e2e-l1b/qubes-guid.fix -N e2e-l1b-gui -c 0xf57900 -i /usr/share/icon
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 1 of 5)
saved /tmp/e2e-l1b/shot-fix-tray.png 1024x768
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 2 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 3 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 4 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 5 of 5)
regression: open a normal window
$ xdotool search --name l1b-regression-window getwindowname
l1b-regression-window
saved /tmp/e2e-l1b/shot-fix-window.png 1024x768
$ python3 parse_msg_map.py rx-fix.bin
handshake bytes skipped: 20
41 messages, bytes 20..788 parsed of 788
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP with nonzero transient_for: 0 of 5
```

</details>

<details><summary>Installed 4.3.20 package (live run)</summary>

```
### run: stock (/usr/bin/qubes-guid)
$ /usr/bin/qubes-guid -N e2e-l1b-gui -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -q -C /var/run/qubes/guid-conf.148 -d 148    (as user)
115729 /usr/bin/qubes-guid -N e2e-l1b-gui -c 0xf57900 -i /usr/share/icons/hicolo
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 1 of 5)
saved /tmp/e2e-l1b/shot-stock-tray.png 1024x768
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 2 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 3 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 4 of 5)
$ qvm-run -u user e2e-l1b-gui 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon 5 of 5)
regression: open a normal window
$ xdotool search --name l1b-regression-window getwindowname
l1b-regression-window
saved /tmp/e2e-l1b/shot-stock-window.png 1024x768
$ python3 parse_msg_map.py rx-stock.bin
handshake bytes skipped: 20
45 messages, bytes 20..928 parsed of 928
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP window=0xa00003 transient_for=0x00000000 override_redirect=0
MSG_MAP with nonzero transient_for: 0 of 5
```

</details>

<details><summary>Generated code for these lines, gcc 13 -O2, before and after</summary>

```
compiled xside.o at 4d8c251 with -Werror: gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
        /* Tray windows shall be visible always */
        struct msg_hdr hdr;
        struct msg_map_info map_info;
        map_info.override_redirect = attr.override_redirect;
        hdr.type = MSG_MAP;
        hdr.window = vm_window->remote_winid;
        write_message(g->vchan, hdr, map_info);
--- generated code
gui-daemon/xside.c:2827
    57a6:	lea    0x28(%rsp),%rcx
    57ab:	lea    0x30(%rsp),%rsi
    57b0:	mov    $0x8,%r8d
gui-daemon/xside.c:2824
    57b6:	mov    0xe8(%rsp),%eax
gui-daemon/xside.c:2825
    57bd:	movl   $0x84,0x30(%rsp)
gui-daemon/xside.c:2827
    57c5:	mov    0x0(%rip),%rdi        # 57cc <process_xevent_core.constprop.0+0x52c>
    57cc:	mov    $0xc,%edx
gui-daemon/xside.c:2824
    57d1:	mov    %eax,0x2c(%rsp)
gui-daemon/xside.c:2826
    57d5:	mov    0x18(%rbx),%rax
gui-daemon/xside.c:2827
    57d9:	movl   $0x8,0x38(%rsp)
gui-daemon/xside.c:2826
    57e1:	mov    %eax,0x34(%rsp)
gui-daemon/xside.c:2827
    57e5:	call   57ea <process_xevent_core.constprop.0+0x54a>

compiled xside.o at 2afc158 with -Werror: gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
        /* Tray windows shall be visible always */
        struct msg_hdr hdr;
        struct msg_map_info map_info = { 0 };
        map_info.override_redirect = attr.override_redirect;
        hdr.type = MSG_MAP;
        hdr.window = vm_window->remote_winid;
        write_message(g->vchan, hdr, map_info);
--- generated code
gui-daemon/xside.c:2824
    57a6:	mov    0xe8(%rsp),%eax
gui-daemon/xside.c:2823
    57ad:	movl   $0x0,0x28(%rsp)
gui-daemon/xside.c:2827
    57b5:	lea    0x28(%rsp),%rcx
    57ba:	lea    0x30(%rsp),%rsi
gui-daemon/xside.c:2825
    57bf:	movl   $0x84,0x30(%rsp)
gui-daemon/xside.c:2827
    57c7:	mov    $0x8,%r8d
    57cd:	mov    $0xc,%edx
    57d2:	mov    0x0(%rip),%rdi        # 57d9 <process_xevent_core.constprop.0+0x539>
gui-daemon/xside.c:2824
    57d9:	mov    %eax,0x2c(%rsp)
gui-daemon/xside.c:2826
    57dd:	mov    0x18(%rbx),%rax
gui-daemon/xside.c:2827
    57e1:	movl   $0x8,0x38(%rsp)
gui-daemon/xside.c:2826
    57e9:	mov    %eax,0x34(%rsp)
gui-daemon/xside.c:2827
    57ed:	call   57f2 <process_xevent_core.constprop.0+0x552>
```

</details>

Written with AI assistance.
