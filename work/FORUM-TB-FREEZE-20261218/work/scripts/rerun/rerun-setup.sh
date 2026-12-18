#!/bin/bash
# Lab setup for the capture-kit rerun: stock Whonix-Workstation 18 template,
# a copy with Tor Browser 16.0.4 placed as tb-updater places it, and a
# disposable template without network.
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
BID=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock -w 900 9 || { echo LOCKFAIL; exit 3; }
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START (kit-rerun-setup): qvm-template install of whonix-workstation-18 4.3.0-202611111934 from the local signed RPM (templates-community key), throwaway copies e2e-tbf-ws and e2e-tbf-dvm (no netvm), Tor Browser 16.0.4 in e2e-tbf-ws; no dom0 package change; holding LOCK (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
echo "rpmV-before: $(rpm -V qubes-core-dom0 qubes-gui-daemon qubes-core-admin-client qubes-core-admin-addon-whonix 2>&1 | tr '\n' ' ')"
timeout 1500 qvm-template --keyring /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community install /root/e2e/FORUM-TB-FREEZE-20261218/qubes-template-whonix-workstation-18-4.3.0-202611111934.noarch.rpm 2>&1 | tail -5
qvm-template list --installed | grep whonix
qvm-clone whonix-workstation-18 e2e-tbf-ws
qvm-prefs e2e-tbf-ws kernel 6.18.64-1.fc41
qvm-create --class AppVM --template e2e-tbf-ws --label red --prop template_for_dispvms=True --prop netvm= e2e-tbf-dvm
qvm-features e2e-tbf-dvm appmenus-dispvm 1
qvm-start e2e-tbf-ws
qvm-run -u root --pass-io --no-gui e2e-tbf-ws 'cat > /root/tb.tar.xz' < /root/e2e/FORUM-TB-FREEZE-20261218/tor-browser-linux-x86_64-16.0.4.tar.xz
qvm-run -u root -p --no-gui e2e-tbf-ws 'set -e; sha256sum /root/tb.tar.xz; mkdir -p /var/cache/tb-binary/.tb; tar -xJf /root/tb.tar.xz -C /var/cache/tb-binary/.tb/; rm /root/tb.tar.xz; cat /var/cache/tb-binary/.tb/tor-browser/Browser/tbb_version.json; echo; grep -E "^(Version|BuildID)=" /var/cache/tb-binary/.tb/tor-browser/Browser/application.ini'
qvm-run -u root --pass-io --no-gui e2e-tbf-ws 'mkdir -p /var/cache/tb-binary/.cache/tb/files && cat > /var/cache/tb-binary/.cache/tb/files/tor-browser-linux-x86_64-16.0.4.tar.xz.asc' < /root/e2e/FORUM-TB-FREEZE-20261218/tor-browser-linux-x86_64-16.0.4.tar.xz.asc
qvm-run -u root -p --no-gui e2e-tbf-ws 'printf "%s\n" 16.0.4 > /var/cache/tb-binary/.cache/tb/tbb_version_last_downloaded_save_file; dpkg-query -W qubes-gui-agent xserver-xorg-video-dummyqbs tb-updater 2>/dev/null; sysctl kernel.yama.ptrace_scope'
qvm-shutdown --wait --timeout 120 e2e-tbf-ws
qvm-ls --raw-data --fields name,class,state,template,netvm,kernel | grep -E "tbf|whonix"
echo "rpmV-after: $(rpm -V qubes-core-dom0 qubes-gui-daemon qubes-core-admin-client qubes-core-admin-addon-whonix 2>&1 | tr '\n' ' ')"
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END (kit-rerun-setup): whonix-workstation-18, e2e-tbf-ws and e2e-tbf-dvm ready (removed at the end of the rerun), LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
echo SETUP-DONE
