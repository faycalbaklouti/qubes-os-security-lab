#!/bin/bash
# inside the GUI qube (root): versions and the running x11vnc
rpm -q qubes-gui-vnc qubes-gui-agent x11vnc lightdm lightdm-gtk qubes-vm-guivm qubes-core-agent selinux-policy-targeted
echo "getenforce: $(getenforce)"
echo "lightdm.service: $(systemctl is-active lightdm)"
ls -Z /usr/bin/qubes-run-x11vnc
sha256sum /usr/bin/qubes-run-x11vnc
rpm -V qubes-gui-vnc; echo "rpm -V qubes-gui-vnc exit code: $?"
grep -n 'OPTIONS_VNC=' /usr/bin/qubes-run-x11vnc
ps -eo pid,label,args | grep -E '[x]11vnc|[l]ightdm-gtk-greeter'
