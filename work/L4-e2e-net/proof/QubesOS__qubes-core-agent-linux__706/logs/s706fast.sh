#!/bin/bash
# L4 lane, PR QubesOS/qubes-core-agent-linux#706: qvm-connect-tcp throughput with cheap endpoints
# (head -c /dev/zero | socat  ->  qubes.ConnectTCP  ->  socat to /dev/null), stock and patched
# clients side by side, alternating rounds (ABAB) so drift hits both. Bare metal, KSM off.
set -u
source /root/completion-20261212/L4/lib.sh
SRV=e2e-l4-ts A=e2e-l4-tcs B=e2e-l4-tcp POL=/etc/qubes/policy.d/30-e2e-l4-connecttcp.policy
SIZE=${SIZE:-1073741824} ROUNDS=${ROUNDS:-5}
say() { printf '\n### %s  [%s]\n' "$*" "$(date -u +%FT%TZ)"; }
say "s706fast: boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 xen-runtime; xl info | grep -E "xen_version|nr_cpus"
for vm in $A $B $SRV; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop memory=800 --prop maxmem=800 --prop vcpus=2 $SRV
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop memory=800 --prop maxmem=800 --prop vcpus=2 $A
qvm-create -q -C AppVM -t e2e-l4-t706 -l red --prop netvm= --prop memory=800 --prop maxmem=800 --prop vcpus=2 $B
printf 'qubes.ConnectTCP +5001 %s %s allow\nqubes.ConnectTCP +5002 %s %s allow\nqubes.ConnectTCP +5001 %s %s allow\nqubes.ConnectTCP +5002 %s %s allow\n' $A $SRV $A $SRV $B $SRV $B $SRV > $POL
qvm-start -q $SRV; qvm-start -q $A; qvm-start -q $B
r $SRV "nohup socat -u TCP-LISTEN:5001,bind=127.0.0.1,reuseaddr,fork OPEN:/dev/null >/dev/null 2>&1 & nohup socat TCP-LISTEN:5002,bind=127.0.0.1,reuseaddr,fork SYSTEM:'head -c $SIZE /dev/zero' >/dev/null 2>&1 & true"
for vm in $A $B; do
  r $vm "rpm -q qubes-core-agent-networking qubes-core-qrexec-vm; sha256sum /usr/bin/qvm-connect-tcp; echo gntalloc limit \$(cat /sys/module/xen_gntalloc/parameters/limit); qvm-connect-tcp 5001:$SRV:5001 >/dev/null 2>&1; qvm-connect-tcp 5002:$SRV:5002 >/dev/null 2>&1; sleep 1; pgrep -af 'socat TCP-LISTEN' | sed 's/^[0-9]* //'"
done
run() { # vm dir
  if [ $2 = send ]; then
    r $1 "t0=\$(date +%s.%N); head -c $SIZE /dev/zero | socat -u - TCP:127.0.0.1:5001; t1=\$(date +%s.%N); python3 -c \"print('%.0f' % ($SIZE*8/(\$t1-\$t0)/1e6))\""
  else
    r $1 "t0=\$(date +%s.%N); n=\$(socat -u TCP:127.0.0.1:5002 - | wc -c); t1=\$(date +%s.%N); [ \$n = $SIZE ] || echo SHORT \$n; python3 -c \"print('%.0f' % ($SIZE*8/(\$t1-\$t0)/1e6))\""
  fi
}
say "rounds: Mbit/s per 1 GiB transfer (stock = $A on fedora-44-xfce, patched = $B on e2e-l4-t706)"
printf '%-6s %-5s %10s %10s\n' round dir stock patched
for i in $(seq 1 $ROUNDS); do
  for d in send recv; do
    if [ $((i % 2)) = 1 ]; then a=$(run $A $d); b=$(run $B $d); else b=$(run $B $d); a=$(run $A $d); fi
    printf '%-6s %-5s %10s %10s\n' $i $d "$a" "$b"
  done
done
rm -f $POL
for vm in $A $B $SRV; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
say "end s706fast"
