set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }
export QTMO=900

exec > >(tee logs/L4b-guifw.log) 2>&1
echo "== L4 firewall.rst note 'ICMP and DNS are not accessible with this method' (#8892) $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-manager
Q=e2e-u28-fw
qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label yellow $Q; qvm-prefs $Q maxmem 0; qvm-prefs $Q memory 800; qvm-prefs $Q qrexec_timeout 600
echo "-- writing the rules the Settings > Firewall rules tab writes for 'Limit outgoing Internet connections to: www.qubes-os.org' (qubes-manager's own write_firewall_conf):"
qvm-firewall $Q reset >/dev/null; python3 - <<'PY'
import qubesadmin, qubesadmin.firewall as fw
import qubesmanager.firewall as m
cls = [c for c in vars(m).values() if isinstance(c, type) and hasattr(c, 'write_firewall_conf')][0]
print("using", cls.__name__ + ".write_firewall_conf from", m.__file__)
vm = qubesadmin.Qubes().domains['e2e-u28-fw']
cls.write_firewall_conf(vm, {'allow': False, 'expire': 0, 'rules': [fw.Rule(None, action='accept', dsthost='www.qubes-os.org')]})
PY
qvm-firewall $Q list
ready $Q; IPQ=$(qvm-prefs $Q ip); echo "qube ip $IPQ"
cap() { # $1 = label; tcpdump on sys-net's uplink while the qube tries ping + DNS + HTTPS
  qvm-run -p -u root sys-net "rm -f /tmp/u28cap.txt; (setsid timeout 900 tcpdump -n -l -i eth0 'icmp or port 53' </dev/null >/tmp/u28cap.txt 2>&1 &); sleep 2; command -v tcpdump" < /dev/null
  N=u28-leak-check-$RANDOM.example.org
  qvm-run -p $Q "echo '-- $1: in the qube'; curl -sS -m 10 -o /dev/null -w 'https://www.qubes-os.org -> %{http_code}\n' https://www.qubes-os.org 2>&1 | tail -1; curl -sS -m 8 -o /dev/null -w 'https://example.com -> %{http_code}\n' https://example.com 2>&1 | tail -1; getent hosts $N >/dev/null; echo \"getent hosts $N -> exit \$?\"; ping -c 2 -W 2 192.0.2.77 >/dev/null 2>&1; echo \"ping 192.0.2.77 -> exit \$?\"" < /dev/null
  sleep 3
  echo "-- $1: seen on sys-net eth0 (packets that got past the firewall qube):"
  qvm-run -p -u root sys-net "pkill -f 'tcpdump -n -l -i eth0' ; sleep 1; grep -E 'ICMP|$N|192.0.2.77' /tmp/u28cap.txt | sed 's/^/   /'; echo \"   [$(grep -c -E 'ICMP echo request|$N' /tmp/u28cap.txt) matching packets]\"" < /dev/null
}
echo; echo "######## rules as the Settings tab writes them"; cap "GUI-limited"
echo; echo "######## page: the hidden rules 'can be changed via the qvm-firewall program'"
qvm-firewall $Q del accept specialtarget=dns; qvm-firewall $Q del accept proto=icmp; qvm-firewall $Q list
cap "DNS+ICMP rules removed"

echo '[[SCRIPT-END L4b-guifw]]'
