#!/bin/bash
echo '$ pacman -Q xorg-server qubes-vm-gui'
pacman -Q xorg-server qubes-vm-gui
echo
echo '$ grep -E "Loading .*(dummyqbs|qubes)_drv|ABI class: X.Org (Video|XInput)" /var/log/Xorg.0.log'
grep -E "Loading /usr/lib/xorg/modules/drivers/(dummyqbs|qubes)_drv|ABI class: X.Org (Video|XInput)" /var/log/Xorg.0.log
echo
echo '$ grep -c "ABI major version" /var/log/Xorg.0.log'
grep -c "ABI major version" /var/log/Xorg.0.log
exec sleep 900
