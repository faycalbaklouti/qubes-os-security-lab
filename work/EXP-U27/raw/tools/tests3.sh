# EXP-U27 attempt 2: added tests (source lib.sh, tests.sh, tests2.sh first)
WSQ=e2e-u27-ws; SW=sys-whonix
summ() { python3 $T/analyze.py $D > $D/summary.txt 2>&1; python3 $T/timeline.py $D | tee $D/timeline.txt; }
ws_prep() { up_q $SW $WSQ; push $WSQ $T/probe.py; qr $WSQ 'nft flush ruleset 2>/dev/null; iptables -F 2>/dev/null; iptables -P OUTPUT ACCEPT 2>/dev/null; true; ip -br a; ip r'; }
# provides_network turned on at runtime on a running qube that was started without it, then a client is moved behind it
t5_provides_runtime() {
  newtest t5-provides-runtime; up_q $FWA $C2 $C1; restrict $C1
  qvm-prefs $C2 provides_network > $D/c2-provides-before.txt
  qr $C2 'cat /proc/sys/net/ipv4/ip_forward; systemctl is-active qubes-firewall qubes-network; ls /run/qubes-service' > $D/c2-state-before.txt 2>&1
  sniff_start; probe_start $C1 120; sleep 8
  ev "qvm-prefs c2 provides_network True (c2 running, started without it)"; qvm-prefs $C2 provides_network True; ev done
  qr $C2 'echo 1 > /proc/sys/net/ipv4/ip_forward; echo forward-on' > $D/c2-forward-on.txt 2>&1
  ev "c2 (now a net qube without qubes-firewall) has ip_forward=1 (as e.g. a container engine would set); move c1 behind c2"
  qvm-prefs $C1 netvm $C2 > $D/c1-netvm-set.txt 2>&1; ev "returned rc=$? $(head -c 200 $D/c1-netvm-set.txt | tr '\n' ' ')"
  sleep 3; qr $C2 'systemctl is-active qubes-firewall; nft list tables; ip -br a' > $D/c2-state-after.txt 2>&1; xlnet after $C1
  sleep 30
  ev "move c1 back to fwa"; qvm-prefs $C1 netvm $FWA; ev done; sleep 10
  probe_stop $C1; sniff_stop
  qvm-prefs $C2 provides_network False > $D/c2-provides-reset.txt 2>&1; qr $C2 'echo 0 > /proc/sys/net/ipv4/ip_forward'
  summ; }

# all clients, no transition: c1/c2/c3 may only send udp-allowed in the clear; vc only through the tunnel; ws nothing in the clear
t0_all() { newtest t0-all-$1; up_q $FWA $C1 $C2 $C3 $VPN $VC $SW $WSQ; restrict $C1; restrict $C2; restrict $C3; c3net
  sniff_start; for q in $C1 $C2 $C3 $VC $WSQ; do probe_start $q 40; done; sleep 45
  for q in $C1 $C2 $C3 $VC $WSQ; do probe_stop $q; done; sniff_stop; summ; }

# control for t3: tighten with a healthy daemon (how fast does a drop take effect?)
t3_control() { newtest t3-control; up_q $FWA $C1; restrict $C1; sleep 3
  sniff_start; probe_start $C1 60; sleep 10
  ev "dropall c1 (daemon healthy)"; dropall $C1; ev done; sleep 25
  ev "restrict c1 again"; restrict $C1; ev done; sleep 15
  probe_stop $C1; sniff_stop; nftdump $FWA after; summ; }
# nft fails at runtime while a client that fwa never served is moved behind fwa (new per-IP chain needed)
t3_nftfail_newclient() { newtest t3-nftfail-newclient; up_q $FWA $VPN $VC
  qr $FWA 'touch /run/u27-nft-fail'; sleep 1
  sniff_start; probe_start $VC 90; sleep 8
  ev "netvm vc vpn->fwa while nft fails for qubes-firewall in fwa (vc's rules: default accept)"; qvm-prefs $VC netvm $FWA; ev returned
  sleep 30; qr $FWA 'systemctl status qubes-firewall --no-pager 2>&1 | head -6; journalctl -u qubes-firewall --since "-1 min" --no-pager | tail -n 15' > $D/fw-journal.txt 2>&1
  nftdump $FWA during
  ev "flag off"; qr $FWA 'rm -f /run/u27-nft-fail'; ev done; sleep 20
  ev "netvm vc back to vpn"; qvm-prefs $VC netvm $VPN; ev done; sleep 10
  probe_stop $VC; sniff_stop; summ; }
