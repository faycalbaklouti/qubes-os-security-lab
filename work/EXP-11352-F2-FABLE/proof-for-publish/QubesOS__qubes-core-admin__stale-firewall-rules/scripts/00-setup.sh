#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
EV=$D/setup-events.log
mkdir -p "$D"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)" | tee "$D/host.txt"
{ uname -r; xl info | grep -E 'xen_version|xen_extra'; cat /sys/kernel/mm/ksm/run; rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 qubes-db-dom0 python3-qubesdb xen-runtime libvirt-daemon-driver-libxl 2>&1; rpm -V qubes-core-dom0 | grep -v __pycache__; qubes-prefs default_netvm; } >> "$D/host.txt" 2>&1

mk() {
    local name=$1 tpl=$2
    if ! qvm-check -q "$name" 2>/dev/null; then
        qvm-create --class AppVM --template "$tpl" --label red "$name"
    fi
    qvm-prefs "$name" memory 500
    qvm-prefs "$name" maxmem 0
    qvm-prefs "$name" autostart False
}
mk "$UP" "$TPL"; qvm-prefs "$UP" provides_network True; qvm-prefs "$UP" netvm ''
mk "$FW1" "$TPL"; qvm-prefs "$FW1" provides_network True; qvm-prefs "$FW1" netvm "$UP"
mk "$FW2" "$TPL"; qvm-prefs "$FW2" provides_network True; qvm-prefs "$FW2" netvm "$UP"
mk "$C1" "$TPL"; qvm-prefs "$C1" netvm "$FW1"
mk "$C2" "$TPL"; qvm-prefs "$C2" netvm "$FW1"
mk "$DVM" "$TPL"; qvm-prefs "$DVM" template_for_dispvms True; qvm-prefs "$DVM" netvm "$FW1"
if qvm-check -q debian-13-xfce 2>/dev/null; then
    mk "$FWDEB" debian-13-xfce; qvm-prefs "$FWDEB" provides_network True; qvm-prefs "$FWDEB" netvm "$UP"
fi
for q in "$UP" "$FW1" "$FW2" "$C1" "$C2"; do qvm-start --skip-if-running "$q" || ev "start $q failed"; done

for f in sniff.py dnsd.py; do
    qvm-run --no-gui --pass-io -u root "$UP" "cat > /rw/config/$f && chmod +x /rw/config/$f" < "$D/$f"
done
for q in "$C1" "$C2"; do
    qvm-run --no-gui --pass-io -u root "$q" 'cat > /rw/config/probe.py && chmod +x /rw/config/probe.py' < "$D/probe.py"
done
qr "$C1" 'printf "#!/bin/sh\npython3 -u /rw/config/probe.py > /run/test-probe.log 2>&1 &\n" > /rw/config/rc.local; chmod +x /rw/config/rc.local; pgrep -f /rw/config/probe.py >/dev/null || /rw/config/rc.local'
UPIP=$(ipof "$UP")
qr "$UP" "
systemctl stop test-dns 2>/dev/null; systemctl reset-failed test-dns 2>/dev/null
nft flush chain ip qubes custom-input
nft add rule ip qubes custom-input iifgroup 2 udp dport 53 accept
nft flush chain ip qubes dnat-dns
nft add rule ip qubes dnat-dns ip daddr 10.139.1.1 udp dport 53 dnat to $UPIP
nft add rule ip qubes dnat-dns ip daddr 10.139.1.2 udp dport 53 dnat to $UPIP
systemd-run --unit=test-dns python3 -u /rw/config/dnsd.py
sleep 1; systemctl is-active test-dns; nft list chain ip qubes dnat-dns
" > "$D/up-dns-setup.txt" 2>&1
{
    for q in "$UP" "$FW1" "$FW2" "$C1" "$C2" "$DVM"; do echo "$q qid=$(qvm-prefs "$q" qid) ip=$(ipof "$q") netvm=$(qvm-prefs "$q" netvm) state=$(state "$q")"; done
    echo "--- template packages"
    qr "$FW1" 'cat /etc/fedora-release; rpm -q qubes-core-agent qubes-core-agent-networking nftables systemd python3; rpm -V qubes-core-agent-networking; sha256sum /usr/lib/python3*/site-packages/qubesagent/firewall.py; systemctl is-active qubes-firewall qubes-network; cat /etc/resolv.conf'
    echo "--- lookup timing from fw1"
    qr "$FW1" 'resolvectl flush-caches 2>/dev/null; python3 -c "
import socket,time
for n in (\"fast.example.com\", \"allow.example.com\"):
    t=time.time(); r=socket.getaddrinfo(n, None, socket.AF_INET); print(n, \"%.2fs\" % (time.time()-t), r[0][4][0])
"'
} > "$D/setup-state.txt" 2>&1
cat "$D/up-dns-setup.txt" "$D/setup-state.txt"
echo SETUP-DONE
