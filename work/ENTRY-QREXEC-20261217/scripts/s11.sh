#!/bin/sh
cd /srv/qubes-lab/repos
echo "##### api decorator (main)"; grep -n -E "dest_adminvm|wants_arg|wants_payload|def method|self.dest.name|enforce\(" qubes-core-admin/qubes/api/__init__.py | head -30
echo "##### new qubes-rpc files on main vs release4.3"
for d in qubes-core-admin qubes-core-admin-linux qubes-core-qrexec qubes-gui-daemon qubes-desktop-linux-common qubes-notification-proxy qubes-video-companion qubes-app-linux-usb-proxy qubes-core-agent-linux qubes-gui-agent-linux; do
  echo "-- $d"; git -C $d diff --name-status origin/release4.3 origin/main -- qubes-rpc qubes-rpc-dom0 qubes-rpc-policy policy.d window-icon-updater qubesappmenus 2>/dev/null | head -12
done
echo "##### icon-receiver history"; git -C qubes-gui-daemon log --format="%h %cd %s" --date=short -6 -- window-icon-updater/icon-receiver; git -C qubes-gui-daemon log --format="%h %cd %s" --date=short -3 origin/release4.3 -- window-icon-updater/icon-receiver
echo "##### tinyproxy CVE evidence"; grep -rln -E "CVE-2023-49606|CVE-2022-40468|tinyproxy.{0,40}(1\.11|CVE)" /srv/qubes-lab/runs/completion-20261212/*/ --include=*.md --include=*.txt --include=*.tsv 2>/dev/null | head -10

