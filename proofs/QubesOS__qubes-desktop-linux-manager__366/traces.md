Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t366.sh`):

<details><summary>Setup and before: official 4.3.26 RPM</summary>

```
# e2e-l2-usb (root): qubesdb-write /qubes-usb-devices/1-9/desc 'dead:beef <span\x20foreground="red"\x20size="xx-large"><b>FAKE\x20DOM0</b></span>\x20&amp;\x20"USB" Disk SER123' ...
# dom0: qvm-device usb list; systemctl --user restart qubes-widget@qui-devices.service; click the tray icon, hover the USB row

== 2026-12-12T13:50:22Z qubes-desktop-linux-manager#366 head cc17bfb885d1 (backported onto v4.3.26 as ef2a822e)
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
/dev/loop0
1-9/desc = dead:beef <span\x20foreground="red"\x20size="xx-large"><b>FAKE\x20DOM0</b></span>\x20&amp;\x20"USB" Disk SER123
1-9/interfaces = :080650:
1-9/usb-ver = 2
e2e-l2-usb:1-9  USB_Storage: <span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> &amp; "USB" SER123  
e2e-l2-usb:loop0      Block_Storage: hosted by e2e-l2-usb /root/l2e.img                                                                    

######## stock
OK   qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
   markup_escape_text uses: 0
   widget: active pid 1244652
   menu window: 0x1400013 93 26 846 656 qui-devices
/root/e2e/L2/shots/366/366-stock-menu.png (1024, 768) colours 1721 black% 0.1
   OR window: 0x1400013 93 26 846 656 qui-devices
   OR window: 0x14000d1 681 46 349 729 qui-devices
/root/e2e/L2/shots/366/366-stock-submenu.png (1024, 768) colours 2524 black% 0.2
```

</details>

<details><summary>After: 4.3.26 + this commit, and restore</summary>

```
######## bpdlm366
OK   qubes-desktop-linux-manager-4.3.26-1.bpdlm366.fc41.noarch
qubes-desktop-linux-manager-4.3.26-1.bpdlm366.fc41.noarch
   markup_escape_text uses: 4
   widget: active pid 1244874
   menu window: 0x1400013 93 26 846 644 qui-devices
/root/e2e/L2/shots/366/366-bpdlm366-menu.png (1024, 768) colours 1527 black% 0.1
   OR window: 0x1400013 93 26 846 644 qui-devices
   OR window: 0x14000cf 324 59 706 716 qui-devices
/root/e2e/L2/shots/366/366-bpdlm366-submenu.png (1024, 768) colours 2160 black% 0.3

######## restore
OK   qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
rpm -V clean
e2e-l2-usb shut down
```

</details>
