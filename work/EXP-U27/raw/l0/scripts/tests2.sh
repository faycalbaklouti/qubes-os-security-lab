# EXP-U27 tests part 2 (source lib.sh and tests.sh first)
bootprobe_on() { local c=$1; push $c $T/probe.py; qr $c "cp /root/u27/probe.py /home/user/u27probe.py; grep -q u27probe /rw/config/rc.local 2>/dev/null || printf '#!/bin/sh\nsetsid nohup python3 /home/user/u27probe.py $c-boot 100 150 /home/user/probe-boot.log >/dev/null 2>&1 &\n' >> /rw/config/rc.local; chmod +x /rw/config/rc.local; rm -f /home/user/probe-boot.log; cat /rw/config/rc.local"; }
bootprobe_off() { local c=$1; qr $c "sed -i '/u27probe/d' /rw/config/rc.local; true"; }

t5_boot_stale() { local n=$1
  newtest t5-boot-stale-$n; up_q $FWA $C1; qvm-prefs $C1 netvm $FWA; openfw $C1; sleep 4; bootprobe_on $C1
  qvm-shutdown --wait $C1; restrict $C1; qdbfw $FWA stale-while-halted; fwlist $C1 current
  sniff_start; sleep 3
  ev "qvm-start c1 (rules tightened while halted; fwa still holds the old accept rules)"; qvm-start $C1; ev "qvm-start returned"
  sleep 45; qdbfw $FWA after; qr $C1 'cat /home/user/probe-boot.log' > $D/probe-boot.log; bootprobe_off $C1
  sniff_stop; summ; }

t5_qubesd_restart() { local delay=$1
  newtest t5-qubesd-restart-at-$delay; up_q $FWA; qvm-check --running $C1 >/dev/null 2>&1 && qvm-shutdown --wait $C1
  qvm-prefs $C1 netvm $FWA; restrict $C1
  qvm-start $C1; bootprobe_on $C1; qvm-shutdown --wait $C1
  sniff_start; sleep 3
  ev "qvm-start c1 in background"; (qvm-start $C1 > $D/qvm-start.out 2>&1; echo "rc=$?" >> $D/qvm-start.out) &
  sleep $delay; ev "systemctl restart qubesd (+$delay s)"; systemctl restart qubesd; ev "qubesd restarted"
  wait; ev "qvm-start finished: $(tail -n 1 $D/qvm-start.out)"
  sleep 5; ev "state: $(qvm-ls --raw-data --fields NAME,STATE e2e-u27-c1 2>&1 | tr '\n' ' ')"
  qvm-check --running $C1 >/dev/null 2>&1 || { ev "c1 not running; starting again"; qvm-start $C1; ev "started"; }
  sleep 40; qdbfw $FWA after; nftdump $FWA after; qr $C1 'cat /home/user/probe-boot.log' > $D/probe-boot.log; bootprobe_off $C1
  sniff_stop; summ; }

t5_ipv6_runtime() {
  newtest t5-ipv6-runtime; up_q $FWA $C1; restrict $C1
  qvm-prefs $C1 ip6 > $D/c1-ip6-before.txt 2>&1
  sniff_start; probe_start $C1 150; sleep 8
  ev "qvm-features e2e-u27-up ipv6 1 (fwa and c1 running)"; qvm-features e2e-u27-up ipv6 1; ev done
  { echo "c1 ip6: $(qvm-prefs $C1 ip6)"; echo "fwa ip6: $(qvm-prefs $FWA ip6)"; echo "fwa gateway6: $(qvm-prefs $FWA gateway6)"; } > $D/after-feature.txt 2>&1
  qdbfw $FWA after-feature; qr $C1 'echo ip6=$(qubesdb-read /qubes-ip6); echo gw6=$(qubesdb-read /qubes-gateway6); ip -6 -br a' > $D/c1-v6-after-feature.txt 2>&1
  ev "hostile c1 assigns its would-be IPv6 itself"; qr $C1 "ip -6 addr add $(qvm-prefs $C1 ip6)/128 dev eth0; ip -6 route add $(qvm-prefs $FWA gateway6) dev eth0; ip -6 route add default via $(qvm-prefs $FWA gateway6) dev eth0; ip -6 -br a; ip -6 r" > $D/c1-selfassign.txt 2>&1
  sleep 15
  ev "restart fwa while c1 runs (fwa now gets IPv6 and c1's IPv6 rules)"; qvm-shutdown --force --wait $FWA; qvm-start $FWA; ev "fwa back"
  qdbfw $FWA after-restart; nftdump $FWA after-restart
  qr $C1 "ip -6 addr add $(qvm-prefs $C1 ip6)/128 dev eth0 2>/dev/null; ip -6 route replace default via $(qvm-prefs $FWA gateway6) dev eth0 2>&1; ip -6 -br a" >> $D/c1-selfassign.txt 2>&1
  sleep 30; probe_stop $C1; sniff_stop
  ev "ipv6 feature off again"; qvm-features --unset e2e-u27-up ipv6; summ; }

t1_stale_blast() { local c=$1 n=$2
  newtest t1-staleblast-$c-$n; up_q $FWA $FWB $c
  [ "$(qvm-prefs $c netvm)" = "$FWB" ] || qvm-prefs $c netvm $FWB; openfw $c; sleep 5; qdbfw $FWB prep-open
  qvm-prefs $c netvm $FWA; restrict $c; sleep 5
  fwlist $c current; qdbfw $FWB stale; qdbfw $FWA current
  push $c $T/blast.py
  sniff_start; sleep 2
  qr $c "setsid nohup python3 /root/u27/blast.py $c-blast 40 /root/u27/blast-$TEST.log >/dev/null 2>&1 & true"
  sleep 8
  ev "netvm $c fwa->fwb (fwb still holds the old accept rules for this IP; client blasting raw frames)"; qvm-prefs $c netvm $FWB; ev "returned"
  sleep 35; qdbfw $FWB after; nftdump $FWB after
  qr $c "cat /root/u27/blast-$TEST.log" > $D/blast-$c.log
  sniff_stop; summ; }
