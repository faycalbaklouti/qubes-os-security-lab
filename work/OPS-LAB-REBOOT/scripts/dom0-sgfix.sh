#!/bin/bash
# OPS-LAB-REBOOT (resume): runtime-only `ethtool -K eth0 sg off` in sys-net (no file written; a sys-net restart undoes it), with HTTPS checks from sys-firewall before and after.
# qvm-run is retried because qrexec calls time out while the aws host is overloaded.
export LC_ALL=C
sec() { printf '\n### %s\n' "$*"; }
qrun() {
  local vm=$1 cmd=$2 try out
  for try in 1 2 3; do
    out=$(qvm-run -p --no-gui -u root "$vm" "$cmd" 2>&1) && { printf '%s\n' "$out"; return 0; }
    printf '%s\n' "$out" | grep -q 'qrexec connection timeout' || { printf '%s\n' "$out"; return 1; }
    echo "($(date -u +%T) qrexec to $vm timed out, attempt $try)"
  done
  return 1
}
fw_https() {
  qrun sys-firewall "for i in \$(seq 1 $1); do curl -4 -sS -o /dev/null --max-time 15 -w \"try \$i: http=%{http_code} remote=%{remote_ip} time=%{time_total}s\n\" https://deb.debian.org/ 2>&1 || echo \"try \$i: curl rc=\$?\"; done"
}

sec "before ($(date -u +%T)): sys-net eth0 driver and offloads, and 3 HTTPS tries from sys-firewall"
qrun sys-net 'ethtool -i eth0 | grep -E "^(driver|bus-info)"; ethtool -k eth0 | grep -E "^(scatter-gather|tcp-segmentation-offload|generic-segmentation-offload):"'
fw_https 3

sec "change ($(date -u +%T)): sys-net: ethtool -K eth0 sg off (runtime only)"
qrun sys-net 'ethtool -K eth0 sg off && echo "ethtool -K rc=0"; ethtool -k eth0 | grep -E "^(scatter-gather|tcp-segmentation-offload|generic-segmentation-offload):"'

sec "after ($(date -u +%T)): 5 HTTPS tries from sys-firewall"
fw_https 5

sec "after ($(date -u +%T)): sys-net's own HTTPS"
qrun sys-net 'curl -4 -sS -o /dev/null --max-time 15 -w "sys-net: http=%{http_code} time=%{time_total}s\n" https://deb.debian.org/'
