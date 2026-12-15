Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t197.sh`):

<details><summary>Before: main 4d8c251 RPM</summary>

```
# per build: qvm-start-daemon e2e-l2-app; read /proc/interrupts (evtchn:qubes-guid) and /proc/<guid pid>/status
# xtest_input.py moves 3000 <x> <y> 400 200   (focused qube xterm)
# xtest_input.py keys 500                    (into xterm -e cat)

######## build gdmain
-- install gdmain
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gdmain.fc41.x86_64
   sha256 /usr/bin/qubes-guid cb058feca96e4103  /usr/bin/pacat-simple-vchan e124a095a598f34d
   guid pid 1240421 exe sha256 cb058feca96e4103; its evtchn IRQ line(s): 314 
   round 1: 3000 pointer moves (moves 3000 sent in 0.63 s): evtchn interrupts 3073, guid voluntary context switches 3801
   round 2: 3000 pointer moves (moves 3000 sent in 0.62 s): evtchn interrupts 3100, guid voluntary context switches 3750
   round 3: 3000 pointer moves (moves 3000 sent in 0.66 s): evtchn interrupts 2997, guid voluntary context switches 3507
   500 key presses (keys 500 sent in 0.31 s): evtchn interrupts 1060, guid voluntary context switches 1055
/root/e2e/L2/shots/197/197-gdmain-typed.png (1024, 768) colours 2533 black% 1.3
   guid alive: yes
```

</details>

<details><summary>After: this branch (aa2cd140) RPM, and stock restore</summary>

```
######## build gd197
-- install gd197
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd197.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd197.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd197.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd197.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd197.fc41.x86_64
   sha256 /usr/bin/qubes-guid fe14a13be75fdaf2  /usr/bin/pacat-simple-vchan 2c25cc5589e45bb3
   guid pid 1240691 exe sha256 fe14a13be75fdaf2; its evtchn IRQ line(s): 314 
   round 1: 3000 pointer moves (moves 3000 sent in 0.68 s): evtchn interrupts 0, guid voluntary context switches 2769
   round 2: 3000 pointer moves (moves 3000 sent in 0.68 s): evtchn interrupts 0, guid voluntary context switches 2786
   round 3: 3000 pointer moves (moves 3000 sent in 0.68 s): evtchn interrupts 0, guid voluntary context switches 2788
   500 key presses (keys 500 sent in 0.31 s): evtchn interrupts 113, guid voluntary context switches 213
/root/e2e/L2/shots/197/197-gd197-typed.png (1024, 768) colours 2538 black% 1.3
   guid alive: yes
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
shut down after the test: e2e-l2-app
```

</details>
