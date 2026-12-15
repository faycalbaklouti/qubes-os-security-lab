Full trace of the RPM rerun (bare-metal Qubes OS 4.3.2; verbatim output of `t280.sh`):

<details><summary>Base 2ff799a RPMs in the qube</summary>

```
# in the qube: python3 l2e_gtkload.py anim|argb|tray, xterm; per round: Xorg utime+stime from /proc/<pid>/stat before and after 20 s
# in dom0: xdotool ctrl+click on the xterm for its override-redirect menu, then a full-screen screenshot

== 2026-12-12T11:20:52Z qubes-gui-agent-linux#280 head 595931b12e8f
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
qubes-gui-daemon-4.3.20-1.fc41.x86_64

######## gui-agent gamain
qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
42a83a8930503f986edc49b1405b15f6dbdf87fcf116a2b36169c53cd63ddf35  /usr/lib64/xorg/modules/drivers/dummyqbs_drv.so
   round 1: qube Xorg CPU over 20 s of 30 fps GTK repaint: 32 ticks (1.6% of one CPU)
   round 2: qube Xorg CPU over 20 s of 30 fps GTK repaint: 37 ticks (1.8% of one CPU)
   round 3: qube Xorg CPU over 20 s of 30 fps GTK repaint: 30 ticks (1.5% of one CPU)
   windows of e2e-l2-ga on dom0: L2E-ANIM L2E-ARGB L2E-TRAY L2E-XTERM 
   override-redirect windows (menu): 0x58001c2 0 31 218 430 e2e-l2-ga;
/root/e2e/L2/shots/280/280-gamain-windows.png (1024, 768) colours 3225 black% 1.8
```

</details>

<details><summary>PR 595931b1 RPMs in the qube</summary>

```
######## gui-agent ga280
qubes-gui-agent-4.4.2-1.gamain.fc44   ########################################
active
qubes-gui-agent-4.4.2-1.ga280.fc44.x86_64
4eb411d5d3965aa9b3e9cdf193e8b3821b37d91feb271394369231dd31f821a1  /usr/lib64/xorg/modules/drivers/dummyqbs_drv.so
   round 1: qube Xorg CPU over 20 s of 30 fps GTK repaint: 18 ticks (.9% of one CPU)
   round 2: qube Xorg CPU over 20 s of 30 fps GTK repaint: 17 ticks (.8% of one CPU)
   round 3: qube Xorg CPU over 20 s of 30 fps GTK repaint: 17 ticks (.8% of one CPU)
   windows of e2e-l2-ga on dom0: L2E-ANIM L2E-ARGB L2E-TRAY L2E-XTERM 
   override-redirect windows (menu): 0x48001c7 475 338 218 430 e2e-l2-ga;
/root/e2e/L2/shots/280/280-ga280-windows.png (1024, 768) colours 2412 black% 1.6
lock released 11:24:45
  timeout:  300    cycle:  300
  Standby: 600    Suspend: 0    Off: 900
  DPMS is Enabled
DONE
```

</details>
