#!/bin/sh
cd /srv/qubes-lab/repos
echo "=== /etc/qubes-rpc entries in spec files, Makefiles, debian install files"
for d in qubes-core-admin qubes-core-admin-linux qubes-core-qrexec qubes-gui-daemon qubes-desktop-linux-common qubes-desktop-linux-manager qubes-video-companion qubes-app-linux-input-proxy qubes-app-u2f qubes-app-linux-usb-proxy qubes-core-agent-linux qubes-gui-agent-linux qubes-core-admin-client qubes-core-admin-addon-whonix qubes-mgmt-salt qubes-mgmt-salt-dom0-update qubes-notification-proxy qubes-app-shutdown-idle qubes-core-admin-addon-kicksecure qubes-core-admin-addon-bridge-device qubes-desktop-linux-menu qubes-app-linux-snapd-helper qubes-audio qubes-input-proxy; do
  [ -d $d ] || { echo "MISSING $d"; continue; }
  grep -rIhn --exclude-dir=.git -E "/etc/qubes-rpc/[A-Za-z]|qubes-rpc/(qubes|policy|admin|qvc|ctap|u2f|whonix|sdwdate)\." $d --include="*.spec*" --include="Makefile*" --include="*.install" --include="*.mk" --include="setup.py" --include="meson.build" --include="PKGBUILD" 2>/dev/null | grep -o -E "qubes-rpc/[A-Za-z0-9_.+-]+" | sort -u | sed "s|^|$d |"
done
echo "=== qubes-rpc dirs (file listing)"
for d in qubes-core-admin/qubes-rpc qubes-core-admin-linux/qubes-rpc qubes-core-admin-linux/dom0-updates qubes-core-qrexec/qubes-rpc qubes-core-qrexec/qubes-rpc-dom0 qubes-gui-daemon/qubes-rpc qubes-gui-daemon/window-icon-updater qubes-desktop-linux-common/qubesappmenus qubes-video-companion/qubes-rpc qubes-video-companion/qubes-rpc/services qubes-app-linux-input-proxy/qubes-rpc qubes-app-u2f/qubes-rpc qubes-app-linux-usb-proxy/qubes-rpc; do
  [ -d $d ] && echo "$d: $(ls $d | tr '\n' ' ')"
done
echo "=== which repos mention qubes.Notifications / qubes.GetDate / qubes.GetRandomizedTime / qubes.Log / qubes.SyncAppMenus as a file"
find . -path ./linux -prune -o -type f \( -name "qubes.Notifications*" -o -name "qubes.GetDate*" -o -name "qubes.GetRandomizedTime*" -o -name "qubes.Log*" -o -name "qubes.SyncAppMenus*" -o -name "qubes.NotifyUpdates*" -o -name "qubes.NotifyTools*" -o -name "qubes.FeaturesRequest*" -o -name "qubes.ReceiveUpdates*" -o -name "qubes.WindowIconUpdater*" -o -name "policy.RegisterArgument*" -o -name "qubes.Input*" -o -name "qvc.*" -o -name "u2f.*" -o -name "ctap.*" -o -name "qubes.UpdatesProxy*" -o -name "qubes.USB*" \) -print 2>/dev/null | grep -v "/.git/" | sort

