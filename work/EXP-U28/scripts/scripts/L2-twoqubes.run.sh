set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L2-twoqubes.log) 2>&1
echo "== L2 firewall.rst 'Enabling networking between two qubes' $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for q in e2e-u28-a e2e-u28-b untrusted; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange $q; qvm-prefs $q maxmem 0; qvm-prefs $q memory 800; qvm-prefs $q qrexec_timeout 600; done; ready e2e-u28-a e2e-u28-b untrusted
qvm-ls -n -O NAME,NETVM,IP,STATE | grep -E "NAME|e2e-u28-a|e2e-u28-b|untrusted|sys-firewall"
IPA=$(qvm-prefs e2e-u28-a ip); IPB=$(qvm-prefs e2e-u28-b ip); IPU=$(qvm-prefs untrusted ip); echo "A=$IPA B=$IPB untrusted=$IPU"
qvm-run -p sys-firewall 'echo sys-firewall boot_id=$(cat /proc/sys/kernel/random/boot_id); rpm -q qubes-core-agent-networking nftables; sudo nft list chain ip qubes custom-forward' < /dev/null
qvm-run -u user e2e-u28-b '(setsid python3 -m http.server 8080 >/tmp/b8080.log 2>&1 &)' < /dev/null
qvm-run -u user e2e-u28-a '(setsid python3 -m http.server 8081 >/tmp/a8081.log 2>&1 &)' < /dev/null
sleep 2
matrix() {
  for pair in "e2e-u28-a $IPB 8080 A->B" "e2e-u28-b $IPA 8081 B->A" "untrusted $IPB 8080 untrusted->B"; do
    set -- $pair
    r=$(qvm-run -p $1 "curl -sS -m 8 -o /dev/null -w '%{http_code}' http://$2:$3/ 2>/dev/null || echo BLOCKED; ping -c 2 -W 2 $2 >/dev/null 2>&1 && echo ping-ok || echo ping-blocked" < /dev/null | tr '\n' ' ')
    printf '   %-14s tcp/%s: %s\n' "$4" "$3" "$r"
  done
}
echo; echo "######## BEFORE any rule (default isolation)"; matrix
echo; echo "######## page commands (firewall VM rule, then rule in B)"
qvm-run -p sys-firewall "sudo nft add rule ip qubes custom-forward ip saddr $IPA ip daddr $IPB ct state new,established,related counter accept" < /dev/null; echo "[rc=$?]"
qvm-run -p e2e-u28-b "sudo nft add rule qubes custom-input ip saddr $IPA ct state new,established,related counter accept" < /dev/null; echo "[rc=$?]"
matrix
qvm-run -p sys-firewall 'sudo nft list chain ip qubes custom-forward' < /dev/null
qvm-run -p e2e-u28-b 'sudo nft list chain ip qubes custom-input' < /dev/null
echo; echo "######## UNDO (rules removed) -> back to isolation"
qvm-run -p sys-firewall 'sudo nft flush chain ip qubes custom-forward' < /dev/null
qvm-run -p e2e-u28-b 'sudo nft flush chain ip qubes custom-input' < /dev/null
matrix

echo '[[SCRIPT-END L2-twoqubes]]'
