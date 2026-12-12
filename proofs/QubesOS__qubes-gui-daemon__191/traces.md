Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0, `:0`; verbatim console output of `t191.sh`, lab host names removed):

<details><summary>Before: merge base 9d1dc96 RPM (qubes-gui-daemon-4.4.0-1.gdmb9d1)</summary>

```
# per case, as the desktop user (same arguments as qvm-start-daemon, plus -f and -p):
/usr/bin/qubes-guid -f -N e2e-l2-app -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$D -d $D -p "_L2E_CARD=c:$(seq -s, 1 1000)"   # case A
# case B: -p _L2E_CARD=c:1,,2   case C: -p _L2E_CARD=c:7,8,9
# then in the qube: xterm -title L2E-191 ...; in dom0: xprop -id <window> _L2E_CARD

== 2026-12-12T09:46:50Z qubes-gui-daemon#191 head c61820dec999
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
qubes-gui-agent-4.3.21-1.fc44.x86_64
qube e2e-l2-app domid=674

######## build gdmb9d1
-- install gdmb9d1
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gdmb9d1.fc41.x86_64
   sha256 /usr/bin/qubes-guid 2f1c12d9f3a0f13d  /usr/bin/pacat-simple-vchan f4675a78c9db8c83
-- case A: valid list of 1000 cardinals
   no window of e2e-l2-app on :0
/root/e2e/L2/shots/191/191-gdmb9d1-valid.png (1024, 768) colours 2702 black% 0.4
   qubes-guid output:
     Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: (old_top == initial_top (av) && old_size == 0) || ((unsigned long) (old_size) >= MINSIZE && prev_inuse (old_top) && ((unsigned long) old_end & (pagesize - 1)) == 0)
     timeout: the monitored command dumped core
     Aborted
     exit=134
-- case B: empty element (c:1,,2)
   no window of e2e-l2-app on :0
/root/e2e/L2/shots/191/191-gdmb9d1-empty.png (1024, 768) colours 2841 black% 0.4
   qubes-guid output:
     qubes-guid: xside.c:4610: parse_cmdline_prop: Assertion `i == nelements' failed.
     timeout: the monitored command dumped core
     Aborted
     exit=134
-- case C: normal property 3 values
   window 67109259 of e2e-l2-app is shown; _L2E_CARD has 3 values: _L2E_CARD(CARDINAL) = 7, 8, 9
/root/e2e/L2/shots/191/191-gdmb9d1-small.png (1024, 768) colours 3662 black% 0.4
   qubes-guid output:
     Icon size: 128x128
     exit=124
```

</details>

<details><summary>After: PR head c61820de RPM (qubes-gui-daemon-4.4.0-1.gd191)</summary>

```
######## build gd191
-- install gd191
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd191.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd191.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd191.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd191.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd191.fc41.x86_64
   sha256 /usr/bin/qubes-guid f23bea14a3518014  /usr/bin/pacat-simple-vchan fc9ab057112dadc6
-- case A: valid list of 1000 cardinals
   window 67109259 of e2e-l2-app is shown; _L2E_CARD has 1000 values: _L2E_CARD(CARDINAL) = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
/root/e2e/L2/shots/191/191-gd191-valid.png (1024, 768) colours 3547 black% 0.4
   qubes-guid output:
     Icon size: 128x128
     exit=124
-- case B: empty element (c:1,,2)
   no window of e2e-l2-app on :0
/root/e2e/L2/shots/191/191-gd191-empty.png (1024, 768) colours 2739 black% 0.4
   qubes-guid output:
     qubes-guid: Invalid cardinal value in -p argument: ''
     exit=1
-- case C: normal property 3 values
   window 71303563 of e2e-l2-app is shown; _L2E_CARD has 3 values: _L2E_CARD(CARDINAL) = 7, 8, 9
/root/e2e/L2/shots/191/191-gd191-small.png (1024, 768) colours 3526 black% 0.4
   qubes-guid output:
     Icon size: 128x128
     exit=124
```

</details>

<details><summary>Regression: PR build started by qvm-start-daemon, then stock 4.3.20 restored</summary>

```
######## regression: patched build, guid started the normal way by qvm-start-daemon (no -p)
e2e-l2-app: Starting GUI
e2e-l2-app: AUDIO process exists. Skipping.
e2e-l2-app: Sending monitor layout
525704 /usr/bin/qubes-guid -N e2e-l2-app -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.674
/root/e2e/L2/shots/191/191-regression-gd191.png (1024, 768) colours 5028 black% 0.4
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
e2e-l2-app: Starting GUI
e2e-l2-app: AUDIO process exists. Skipping.
e2e-l2-app: Sending monitor layout
527737 /usr/bin/qubes-guid -N e2e-l2-app -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -
  timeout:  300    cycle:  300
  Standby: 600    Suspend: 0    Off: 900
  DPMS is Enabled
lock released 09:49:39
DONE
```

</details>
