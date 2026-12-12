Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t196.sh`):

<details><summary>Before: main 4d8c251 RPM</summary>

```
Xephyr :17 -ac -screen 800x560 -noreset   # as the desktop user, LD_PRELOAD=shmoverride.so
xprop -display :17 -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 0
xprop -display :17 -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,800,560
DISPLAY=:17 qubes-guid -f -N e2e-l2-app ... -d <domid> &   # then an xterm in the qube
xprop -display :17 -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2

######## build gdmain
-- install gdmain
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gdmain.fc41.x86_64
   sha256 /usr/bin/qubes-guid cb058feca96e4103  /usr/bin/pacat-simple-vchan e124a095a598f34d
   Xephyr :17 pid 1200200, shm.id.17: /var/run/qubes/shm.id.17
-- :17 root before:
   _NET_CURRENT_DESKTOP(CARDINAL) = 0
   _NET_WORKAREA(CARDINAL) = 0, 0, 800, 560
-- qubes-guid pid 1200276 alive: yes; qube windows on :17: 1
/root/e2e/L2/shots/196/196-gdmain-1-before-change.png (1024, 768) colours 8866 black% 53.8
-- set _NET_CURRENT_DESKTOP=2 while _NET_WORKAREA has only 1 entry (a window-manager bug state)
-- qubes-guid pid 1200276 alive: no; qube windows on :17: 0
/root/e2e/L2/shots/196/196-gdmain-2-after-change.png (1024, 768) colours 8866 black% 58.0
-- set a valid state again (3 desktops, current 2)
-- qubes-guid alive: no
-- qubes-guid stderr:
   Icon size: 128x128
   Falling back to setting _NET_WM_USER_TIME on the root window
   ErrorHandler: BadValue (integer parameter out of range for operation)
                    Major opcode: 20 (X_GetProperty)
                    Minor opcode: 0
                    Value:        0x8
                    Failed serial number:  975
                    Current serial number: 975
```

</details>

<details><summary>After: this branch (bd2b839c) RPM</summary>

```
######## build gd196
-- install gd196
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd196.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd196.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd196.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd196.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd196.fc41.x86_64
   sha256 /usr/bin/qubes-guid 4a5ac251291c98d4  /usr/bin/pacat-simple-vchan 1935b0a2a1ed79e8
   Xephyr :17 pid 1203732, shm.id.17: /var/run/qubes/shm.id.17
-- :17 root before:
   _NET_CURRENT_DESKTOP(CARDINAL) = 0
   _NET_WORKAREA(CARDINAL) = 0, 0, 800, 560
-- qubes-guid pid 1203801 alive: yes; qube windows on :17: 1
/root/e2e/L2/shots/196/196-gd196-1-before-change.png (1024, 768) colours 12087 black% 53.8
-- set _NET_CURRENT_DESKTOP=2 while _NET_WORKAREA has only 1 entry (a window-manager bug state)
-- qubes-guid pid 1203801 alive: yes; qube windows on :17: 1
/root/e2e/L2/shots/196/196-gd196-2-after-change.png (1024, 768) colours 12087 black% 53.8
-- set a valid state again (3 desktops, current 2)
-- qubes-guid alive: yes
-- qubes-guid stderr:
      act_fmt 32 (expected 32)
      nitems 4 (expected 12)
      act_type 6 (expected 6)
   Using old values:
         x: 0
         y: 0
     width: 800
    height: 560
```

</details>

<details><summary>Regression: real xfwm4 session, workspaces and maximize</summary>

```
######## regression on the real :0 xfwm4 session with the PR build (guid started by qvm-start-daemon)
e2e-l2-app: Starting GUI
e2e-l2-app: AUDIO process exists. Skipping.
e2e-l2-app: Sending monitor layout
guid pid 1204181 exe sha 4a5ac251291c98d4
0  * DG: 1024x768  VP: 0,0  WA: 0,31 1024x737  Workspace 1
1  - DG: 1024x768  VP: N/A  WA: 0,31 1024x737  Workspace 2
2  - DG: 1024x768  VP: N/A  WA: 0,31 1024x737  Workspace 3
3  - DG: 1024x768  VP: N/A  WA: 0,31 1024x737  Workspace 4
_NET_WORKAREA(CARDINAL) = 0, 31, 1024, 737, 0, 31, 1024, 737, 0, 31, 1024, 737, 0, 31, 1024, 737
switched to desktop 1, guid alive: yes
switched to desktop 0, guid alive: yes
   maximized geometry: Window 58720651   Position: 0,55 (screen: 0)   Geometry: 1024x713 
/root/e2e/L2/shots/196/196-regress-maximized-gd196.png (1024, 768) colours 1371 black% 0.7
guid alive at end: yes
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
Xephyr removed: package xorg-x11-server-Xephyr is not installed
shut down after the test: e2e-l2-app
```

</details>
