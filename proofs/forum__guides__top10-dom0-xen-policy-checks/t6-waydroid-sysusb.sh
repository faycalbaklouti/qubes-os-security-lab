#!/bin/bash
# forum-guides T6: (a) guide 23356 (Waydroid template) firewall unit on an emulated Waydroid bridge;
# (b) guide 23380 (Quick Quality-of-Life Improvements) "Prevent loss of control from sys-usb shutdown" units.
set -u
L=/root/completion-20261212/forum-guides/t6; cd $L
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
VM=test-wd
qvm-create -t debian-13-xfce -l red $VM --prop netvm=sys-firewall --prop qrexec_timeout=600 >/dev/null 2>&1; qvm-start $VM >/dev/null 2>&1
ip=$(qvm-prefs $VM ip); echo "qube $VM ip=$ip template=$(qvm-prefs $VM template)"
qvm-run -p -u root $VM 'dpkg-query -W qubes-core-agent-networking; ip -d link show eth0 | grep -oE "group [a-z0-9]+"; nft list chain ip qubes forward'
qvm-run -p -u root $VM 'bash -s' < $L/wd-vm-setup.sh
vif=$(qvm-run -p -u root sys-firewall "ip -o route get $ip" | grep -oE 'dev [^ ]+' | awk '{print $2}')
qvm-run -p -u root sys-firewall "ip route replace 192.168.240.0/24 via $ip dev $vif" ; echo "sys-firewall (stands in for a compromised netvm) routes 192.168.240.0/24 via $VM ($vif)"
up() { echo "  netvm -> container: $(qvm-run -p -u root sys-firewall 'curl -sS --max-time 8 http://192.168.240.112:8000/ 2>&1; echo " exit=$?"' | tr '\n' ' ')"; }
out() { echo "  container -> internet: $(qvm-run -p -u root $VM 'ip netns exec android curl -sS -o /dev/null -w %{http_code} --max-time 20 https://example.com/ 2>&1; echo " exit=$?"' | tr '\n' ' ')"; }
echo '### 1. stock qube firewall (no Waydroid rules)'; up; out
echo '### 2. after the guide'"'"'s waydroid-firewall.service rules'
qvm-run -p -u root $VM 'bash -s' < $L/wd-guide-rules.sh | sed 's/^/    /'; up; out
echo '### 3. safer variant (no inbound-new rule)'
qvm-run -p -u root $VM 'bash -s' < $L/wd-safer.sh | sed 's/^/    /'; up; out
qvm-run -p -u root sys-firewall 'ip route del 192.168.240.0/24' ; qvm-shutdown --wait $VM; qvm-remove -f $VM >/dev/null 2>&1; echo "removed $VM: $(qvm-check $VM 2>&1)"

echo '########## (b) always-on-qube.path / .service from guide 23380, verbatim'
qvm-prefs sys-usb qrexec_timeout 600; echo 'lab-only: sys-usb qrexec_timeout 600'
cat > /etc/systemd/system/always-on-qube.path <<'EOF'
[Path]
PathChanged=/run/qubes/qubesdb.sys-usb.pid

[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/always-on-qube.service <<'EOF'
[Service]
ExecStart=-/usr/bin/qvm-start sys-usb
Type=oneshot
EOF
systemctl daemon-reload; systemctl enable --now always-on-qube.path 2>&1 | tail -1
echo "sys-usb before: $(qvm-ls --raw-data --fields STATE sys-usb)"
qvm-shutdown --wait --timeout 180 sys-usb; echo "qvm-shutdown sys-usb exit $? at $(date -u +%T)"
for i in $(seq 1 60); do s=$(qvm-ls --raw-data --fields STATE sys-usb); [ "$s" = Running ] && break; sleep 3; done
echo "sys-usb $((i*3))s after the user shut it down: $s"
journalctl -u always-on-qube.service --since '-6min' -o cat | tail -4
systemctl disable --now always-on-qube.path >/dev/null 2>&1; rm -f /etc/systemd/system/always-on-qube.path /etc/systemd/system/always-on-qube.service; systemctl daemon-reload; echo 'units removed'
echo '## done'
