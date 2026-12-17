#!/bin/sh
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
cat /etc/qubes-release 2>/dev/null; rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-gui-daemon qubes-notification-daemon qubes-video-companion-dom0 qubes-input-proxy qubes-usb-proxy-dom0 qubes-ctap-dom0 qubes-desktop-linux-common 2>&1
echo "##### /etc/qubes-rpc"
for f in /etc/qubes-rpc/*; do b=$(basename "$f"); if [ -L "$f" ]; then t=$(readlink "$f"); else t=-; fi; o=$(rpm -qf "$f" 2>/dev/null | head -1); echo "$b|$t|$o"; done
echo "##### /etc/qubes/policy.d"
ls -la /etc/qubes/policy.d/ /etc/qubes/policy.d/include/ 2>&1 | awk '{print $5, $9}'
echo "##### non-default policy files content"
for f in /etc/qubes/policy.d/[0-8]*.policy; do echo "== $f ($(rpm -qf $f 2>/dev/null))"; grep -v -E '^[[:space:]]*(#|$)' "$f" | head -20; done
echo "##### include dir non-empty"
for f in /etc/qubes/policy.d/include/*; do n=$(grep -v -E '^[[:space:]]*(#|$)' "$f" | wc -l); echo "$f $n"; done

