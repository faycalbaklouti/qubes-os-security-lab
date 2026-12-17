#!/bin/sh
cd /srv/qubes-lab/repos
echo "##### handler file sizes (main)"
for f in qubes-notification-proxy/qubes-rpc/qubes.Notifications qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus qubes-desktop-linux-common/qubesappmenus/receive.py qubes-gui-daemon/window-icon-updater/icon-receiver qubes-core-admin-linux/dom0-updates/qubes-receive-updates qubes-core-admin-linux/dom0-updates/qfile-dom0-unpacker.c qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument qubes-video-companion/qubes-rpc/services/qvc.ScreenShare qubes-video-companion/qubes-rpc/services/qvc.Webcam qubes-app-linux-input-proxy/qubes-rpc/qubes.InputMouse qubes-app-linux-input-proxy/qubes-rpc/qubes.InputKeyboard qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB.config qubes-core-agent-linux/qubes-rpc/qubes.UpdatesProxy qubes-core-agent-linux/qubes-rpc/qubes.UpdatesProxy.config qubes-whonix/etc/qubes-rpc/qubes.UpdatesProxy.anondist sdwdate-gui/etc/qubes-rpc/sdwdate-gui.ConnectCheck qubes-app-u2f/qubes-rpc/u2f.Authenticate qubes-app-u2f/qubes-rpc/u2f.Register qubes-app-u2f/qubes-rpc/ctap.GetInfo qubes-app-u2f/qubes-rpc/ctap.ClientPin; do
  if [ -e "$f" ]; then echo "$(wc -l < $f) $f :: $(grep -v -E '^\s*(#|$)' $f | head -3 | tr '\n' '|' | cut -c1-160)"; else echo "MISSING $f"; fi
done
echo "##### notification proxy tree"; ls -R qubes-notification-proxy | head -40
echo "##### sys-audio policy"; sed -n '35,95p' qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-audio.sls
echo "##### gui policy template"; sed -n '10,90p' qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja
echo "##### updates proxy salt"; grep -rn -B2 -A6 "UpdatesProxy" qubes-mgmt-salt-dom0-virtual-machines/qvm/*.sls qubes-mgmt-salt-dom0-update 2>/dev/null | grep -v "^--$" | head -40
echo "##### qubes.Log policy/callers"; grep -rn --exclude-dir=.git "qubes.Log" qubes-core-admin qubes-core-agent-linux qubes-core-admin-client qubes-core-qrexec 2>/dev/null | grep -v -E "changelog|LogViewer|/tests/" | cut -c1-200 | head -20
echo "##### whonix.NewStatus and sdwdate handlers"; grep -rln --exclude-dir=.git -E "whonix.NewStatus|sdwdate-gui.Connect|sdwdate.Connect" . 2>/dev/null | grep -v -E "^./linux" | head -20

