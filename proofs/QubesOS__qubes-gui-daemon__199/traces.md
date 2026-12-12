Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t199.sh`):

<details><summary>Before: main 4d8c251 RPM, X server without privcmd</summary>

```
unshare -m --propagation private bash -c 'mount --bind /run/l2e-noprivcmd /dev/xen/privcmd; runuser -u user -- env DISPLAY=:0 LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so Xephyr :18 -ac -screen 800x560 -noreset' &
DISPLAY=:18 qubes-guid -f -N e2e-l2-app ... -d <domid> &   # then an xterm in the qube

######## build gdmain
-- install gdmain
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gdmain.fc41.x86_64
   sha256 /usr/bin/qubes-guid cb058feca96e4103  /usr/bin/pacat-simple-vchan e124a095a598f34d
-- X server without privcmd access
   Xephyr :18 (noprivcmd): ---------- 1 root root 0 Dec 12 13:27 /dev/xen/privcmd sh: line 1: /dev/xen/privcmd: Permission denied  shm.id.18: ls: cannot access '/var/run/qubes/shm.id.18': No such file o
   qubes-guid alive: NO; windows on :18: 0
/root/e2e/L2/shots/199/199-gdmain-noprivcmd.png (1024, 768) colours 1136 black% 57.7
   qubes-guid log:
     Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride
   Xephyr log:
     privcmd-open-denied
     shmoverride constructor running
     xencall: error: Could not obtain handle on privileged command interface: Permission denied
     shmoverride xc_interface_open: Permission denied
     shmoverride: running without override
```

</details>

<details><summary>After: this branch (5d74d55e) RPM, without and with privcmd, and on :0</summary>

```
######## build gd199
-- install gd199
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd199.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd199.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd199.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd199.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd199.fc41.x86_64
   sha256 /usr/bin/qubes-guid 3cc820bf58790bf3  /usr/bin/pacat-simple-vchan 6f977ea978d9654b
-- X server without privcmd access
   Xephyr :18 (noprivcmd): ---------- 1 root root 0 Dec 12 13:27 /dev/xen/privcmd sh: line 1: /dev/xen/privcmd: Permission denied  shm.id.18: /var/run/qubes/shm.id.18
   qubes-guid alive: yes; windows on :18: 1
/root/e2e/L2/shots/199/199-gd199-noprivcmd.png (1024, 768) colours 4042 black% 52.5
   qubes-guid log:
     Icon size: 128x128
     Falling back to setting _NET_WM_USER_TIME on the root window
   Xephyr log:
     privcmd-open-denied
     shmoverride constructor running
     xencall: error: Could not obtain handle on privileged command interface: Permission denied
     shmoverride xc_interface_open (MFN mappings disabled): Permission denied
     shmoverride: running with shm file /var/run/qubes/shm.id.18
-- control/regression: PR build, X server with privcmd access
   Xephyr :18 (privcmd): crw-rw---- 1 root qubes 10, 265 Dec 10 11:31 /dev/xen/privcmd privcmd-open-ok  shm.id.18: /var/run/qubes/shm.id.18
   qubes-guid alive: yes; windows on :18: 1
/root/e2e/L2/shots/199/199-gd199-privcmd.png (1024, 768) colours 4040 black% 52.5
   qubes-guid log:
     Icon size: 128x128
     Falling back to setting _NET_WM_USER_TIME on the root window
   Xephyr log:
     privcmd-open-ok
     shmoverride constructor running
     shmoverride: running with shm file /var/run/qubes/shm.id.18
-- regression: PR build on the real :0 session (qvm-start-daemon)
/root/e2e/L2/shots/199/199-regress-dom0.png (1024, 768) colours 7123 black% 0.2
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
Xephyr removed: package xorg-x11-server-Xephyr is not installed
shut down after the test: e2e-l2-app
```

</details>
