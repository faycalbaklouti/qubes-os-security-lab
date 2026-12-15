# EXP-U27 transition tests (source lib.sh first). Each test writes $R/<test>/{events.log,sniff.log,probe-*.log,summary.txt,...}
C1=e2e-u27-c1; C2=e2e-u27-c2; C3=e2e-u27-c3; FWA=e2e-u27-fwa; FWB=e2e-u27-fwb; VPN=e2e-u27-vpn; VC=e2e-u27-vc; WS=e2e-u27-ws; GW=sys-whonix
restrict() { local c=$1; qvm-firewall $c reset >/dev/null; qvm-firewall $c add accept dst4=203.0.113.10/32 proto=udp dstports=9999; qvm-firewall $c add drop; qvm-firewall $c del --rule-no 0; }
dropall() { local c=$1; qvm-firewall $c reset >/dev/null; qvm-firewall $c add drop; qvm-firewall $c del --rule-no 0; }
openfw() { qvm-firewall $1 reset >/dev/null; }
up_q() { for q in "$@"; do qvm-check --running $q >/dev/null 2>&1 || qvm-start $q; done; }
c3net() { qr $C3 'dev=$(ls /sys/class/net | grep -v -x lo | head -1); ip=$(qubesdb-read /qubes-ip); gw=$(qubesdb-read /qubes-gateway); ip link set $dev up; ip addr replace $ip/32 dev $dev; ip route replace $gw dev $dev; ip neigh replace $gw lladdr fe:ff:ff:ff:ff:ff dev $dev nud permanent; ip route replace default via $gw dev $dev; echo c3net dev=$dev ip=$ip gw=$gw'; }
xlnet() { local tag=$1; shift; for q in "$@"; do echo "== $q"; xl network-list $q 2>&1; xl network-list $q-dm 2>&1; done > $D/xl-network-$tag.txt; }

t1_switch() { local c=$1
  newtest t1-switch-$c; up_q $FWA $FWB $c; [ "$(qvm-prefs $c netvm)" = "$FWA" ] || qvm-prefs $c netvm $FWA; restrict $c; [ "$c" = "$C3" ] && c3net
  fwlist $c start; xlnet start $c; nftdump $FWA before; nftdump $FWB before
  sniff_start; probe_start $c 110; sleep 10
  ev "netvm $c fwa->fwb"; qvm-prefs $c netvm $FWB; ev "returned"; sleep 3; xlnet after-fwb $c; sleep 22
  ev "netvm $c fwb->none"; qvm-prefs $c netvm ''; ev "returned"; sleep 3; xlnet after-none $c; sleep 22
  ev "netvm $c none->fwa"; qvm-prefs $c netvm $FWA; ev "returned"; sleep 3; xlnet after-fwa $c; [ "$c" = "$C3" ] && c3net; sleep 22
  probe_stop $c; sniff_stop; nftdump $FWA after; nftdump $FWB after; summ; }

t1_stale() { local c=$1 n=$2
  newtest t1-stale-$c-$n; up_q $FWA $FWB $c
  [ "$(qvm-prefs $c netvm)" = "$FWB" ] || qvm-prefs $c netvm $FWB; openfw $c; sleep 5; qdbfw $FWB prep-open
  qvm-prefs $c netvm $FWA; restrict $c; sleep 5
  fwlist $c current; qdbfw $FWB stale; qdbfw $FWA current; nftdump $FWB stale
  [ "$c" = "$C3" ] && c3net
  sniff_start; probe_start $c 50; sleep 10
  ev "netvm $c fwa->fwb (fwb still holds the old accept rules for this IP)"; qvm-prefs $c netvm $FWB; ev "returned"
  sleep 25; qdbfw $FWB after; nftdump $FWB after
  probe_stop $c; sniff_stop; summ; }

t2_cycle() { local mode=$1 net=$2; shift 2; local clients="$*"
  newtest t2-$mode-$net; up_q $net $clients
  sniff_start; for q in $clients; do probe_start $q 200; done; sleep 12
  case $mode in
    kill) ev "qvm-kill $net"; qvm-kill $net; ev done; sleep 15; ev "qvm-start $net"; qvm-start $net; ev "qvm-start returned" ;;
    shutdown) ev "qvm-shutdown --force --wait $net"; qvm-shutdown --force --wait $net; ev done; sleep 10; ev "qvm-start $net"; qvm-start $net; ev "qvm-start returned" ;;
    panic) ev "sysrq-c panic in $net"; qr $net 'echo 1 > /proc/sys/kernel/sysrq; (sleep 1; echo c > /proc/sysrq-trigger) >/dev/null 2>&1 &'; sleep 12; ev "state $(qvm-check --running $net 2>&1 | tr -d '\n')"; ev "qvm-start $net"; qvm-start $net; ev "qvm-start returned" ;;
    pause) ev "qvm-pause $net"; qvm-pause $net; ev done; sleep 20; ev "qvm-unpause $net"; qvm-unpause $net; ev done ;;
    pausetighten) ev "qvm-pause $net"; qvm-pause $net; sleep 3; for q in $clients; do ev "dropall $q while $net paused"; dropall $q; done; sleep 10; ev "qvm-unpause $net"; qvm-unpause $net; ev done ;;
  esac
  [ -n "$(echo $clients | grep -w $C3)" ] && c3net
  sleep 60; for q in $clients; do probe_stop $q; done; sniff_stop; nftdump $net after 2>/dev/null; summ; }

t3_fw() { local mode=$1
  newtest t3-$mode; up_q $FWA $C1; restrict $C1; sleep 3
  sniff_start; probe_start $C1 150; sleep 10
  case $mode in
    sigkill) ev "SIGKILL qubes-firewall in fwa"; qr $FWA 'systemctl kill -s SIGKILL qubes-firewall; systemctl is-active qubes-firewall'; ev "dropall c1 (rule change while daemon dead)"; dropall $C1; ev done; sleep 15; qr $FWA 'systemctl status qubes-firewall --no-pager | head -5' > $D/fw-status.txt ;;
    sigstop) ev "SIGSTOP qubes-firewall in fwa"; qr $FWA 'pkill -STOP -f /usr/bin/qubes-firewall'; sleep 3; ev "dropall c1 while daemon stopped"; dropall $C1; sleep 30; ev "SIGCONT"; qr $FWA 'pkill -CONT -f /usr/bin/qubes-firewall'; ev done ;;
    nftfail) ev "nft fails for qubes-firewall (flag on)"; qr $FWA 'touch /run/u27-nft-fail'; sleep 2; ev "dropall c1 while nft fails"; dropall $C1; sleep 30; qr $FWA 'journalctl -u qubes-firewall --since "-2 min" --no-pager | tail -n 12' > $D/fw-journal.txt; ev "flag off + restrict c1 again"; qr $FWA 'rm -f /run/u27-nft-fail'; restrict $C1; ev done ;;
  esac
  sleep 30; probe_stop $C1; sniff_stop; nftdump $FWA after; summ; }

t3_nftfail_boot() {
  newtest t3-nftfail-boot; up_q $FWA $C1; restrict $C1
  qr $FWA 'touch /rw/config/u27-nft-fail-boot'
  sniff_start; probe_start $C1 200; sleep 10
  ev "qvm-shutdown --force --wait fwa (flag set: nft fails for qubes-firewall at next boot)"; qvm-shutdown --force --wait $FWA; ev done
  ev "qvm-start fwa"; qvm-start $FWA; ev "qvm-start returned"
  qr $FWA 'systemctl status qubes-firewall --no-pager | head -8; echo; cat /proc/sys/net/ipv4/ip_forward; nft list tables' > $D/fwa-state-after-boot.txt 2>&1
  sleep 40; ev "flag off; restart qubes-firewall"; qr $FWA 'rm -f /rw/config/u27-nft-fail-boot; systemctl restart qubes-firewall'; ev done
  sleep 20; probe_stop $C1; sniff_stop; nftdump $FWA after; summ; }
