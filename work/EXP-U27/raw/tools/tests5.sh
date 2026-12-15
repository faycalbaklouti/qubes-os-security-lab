# EXP-U27 attempt 2, after the dom0 reboot: topology reset before every test, extra state capture
reset_topo() { up_q $UP $FWA $VPN $C1 $VC
  [ "$(qvm-prefs $C1 netvm)" = "$FWA" ] || qvm-prefs $C1 netvm $FWA
  [ "$(qvm-prefs $VC netvm)" = "$VPN" ] || qvm-prefs $VC netvm $VPN
  restrict $C1; qvm-firewall $VC reset >/dev/null; }
netstate() { local tag=$1; shift; for q in "$@"; do case $q in
  $VPN) qr $VPN 'nmcli -t -f NAME,TYPE,DEVICE con show --active; wg show 2>&1 | grep -E "interface|handshake"; ip r | head -3' > $D/state-$q-$tag.txt 2>&1 ;;
  $SW) qr $SW 'systemctl is-active whonix-firewall tor@default qubes-firewall qubes-network; sysctl -n net.ipv4.ip_forward; nft list tables' > $D/state-$q-$tag.txt 2>&1 ;;
  *) qr $q 'systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward; nft list tables' > $D/state-$q-$tag.txt 2>&1 ;;
  esac; done; }
t2b() { local mode=$1 net=$2; shift 2
  case $net in $SW) up_q $SW "$@" ;; *) reset_topo ;; esac
  t2_cycle $mode $net "$@"; netstate after $net; }

C4=e2e-u27-c4
t5_provides_runtime() {
  newtest t5-provides-runtime; up_q $FWA $C1; restrict $C1
  qvm-check $C4 >/dev/null 2>&1 || { qvm-create --class AppVM --template e2e-u27-f44 --label red $C4; qvm-prefs $C4 netvm ''; qvm-prefs $C4 memory 400; qvm-prefs $C4 maxmem 800; qvm-prefs $C4 qrexec_timeout 600; }
  up_q $C4
  qvm-prefs $C4 provides_network > $D/c4-provides-before.txt
  qr $C4 'cat /proc/sys/net/ipv4/ip_forward; systemctl is-active qubes-firewall qubes-network; ls /run/qubes-service' > $D/c4-state-before.txt 2>&1
  sniff_start; probe_start $C1 120; sleep 8
  ev "qvm-prefs c4 provides_network True (c4 running, started without it)"; qvm-prefs $C4 provides_network True; ev done
  qr $C4 'echo 1 > /proc/sys/net/ipv4/ip_forward; echo forward-on' > $D/c4-forward-on.txt 2>&1
  ev "c4 (now a net qube without qubes-firewall) has ip_forward=1, as a container engine would set it; move c1 behind c4"
  qvm-prefs $C1 netvm $C4 > $D/c1-netvm-set.txt 2>&1; ev "returned rc=$? $(head -c 200 $D/c1-netvm-set.txt | tr '\n' ' ')"
  sleep 3; qr $C4 'systemctl is-active qubes-firewall; nft list tables; ip -br a' > $D/c4-state-after.txt 2>&1; xlnet after $C1
  sleep 30
  ev "move c1 back to fwa"; qvm-prefs $C1 netvm $FWA; ev done; sleep 10
  probe_stop $C1; sniff_stop
  qvm-prefs $C4 provides_network False > $D/c4-provides-reset.txt 2>&1; qr $C4 'echo 0 > /proc/sys/net/ipv4/ip_forward'; qvm-shutdown --wait $C4
  summ; }

t1_switch_vpn() {
  newtest t1-switch-vpn; up_q $FWA $FWB $VPN $VC; reset_topo
  netstate before $VPN; nftdump $FWB before
  sniff_start; probe_start $VC 120; sleep 10
  ev "netvm of the VPN qube fwa->fwb (client vc keeps sending)"; qvm-prefs $VPN netvm $FWB; ev returned
  sleep 3; netstate after-fwb $VPN; sleep 30
  ev "netvm of the VPN qube fwb->fwa"; qvm-prefs $VPN netvm $FWA; ev returned
  sleep 3; netstate after-fwa $VPN; sleep 30
  probe_stop $VC; sniff_stop; nftdump $FWB after; summ; }

t2_panic2() { local net=$1; shift; local clients="$*"
  reset_topo
  newtest t2-panic2-$net; up_q $net $clients
  qr $net 'cat /proc/sys/kernel/panic /proc/sys/kernel/sysrq; uname -r' > $D/panic-settings-before.txt 2>&1
  sniff_start; for q in $clients; do probe_start $q 200; done; sleep 12
  ev "kernel panic in $net: sysrq-c from a transient systemd timer (outlives the qrexec call)"
  qr $net 'echo 1 > /proc/sys/kernel/sysrq; systemd-run --on-active=2 --timer-property=AccuracySec=100ms --unit=u27-panic /bin/sh -c "echo c > /proc/sysrq-trigger"' > $D/panic-trigger.txt 2>&1
  ev "trigger armed rc=$?"
  local i; for i in $(seq 1 70); do qvm-check --running $net >/dev/null 2>&1 || break; sleep 1; done
  ev "state after ${i}s: $(qvm-check --running $net 2>&1 | tr -d '\n')"
  xl list 2>/dev/null > $D/xl-list-after-panic.txt
  journalctl --since "-2 min" --no-pager -o short-iso-precise 2>/dev/null | grep -i -E "$net|crash|panic" | tail -n 20 > $D/dom0-journal-panic.txt
  sleep 10
  ev "qvm-start $net"; qvm-start $net; ev "qvm-start returned rc=$?"
  sleep 60; for q in $clients; do probe_stop $q; done; sniff_stop; nftdump $net after 2>/dev/null; netstate after $net; summ; }

t2_ws() { local mode=$1
  up_q $SW $WSQ
  newtest t2w-$mode-sys-whonix
  push $WSQ $T/probe.py
  qr $WSQ 'nft flush ruleset 2>/dev/null; iptables -F 2>/dev/null; iptables -P OUTPUT ACCEPT 2>/dev/null; sysctl -w kernel.panic_on_warn=0 kernel.panic_on_oops=0; nft list ruleset | wc -l; uptime -s' > $D/ws-compromise.txt 2>&1
  qr $SW 'cat /proc/sys/net/ipv4/ip_forward; systemctl is-active whonix-firewall qubes-network qubes-firewall 2>&1' > $D/sw-state-before.txt 2>&1
  sniff_start; probe_start $WSQ 200; sleep 12
  case $mode in
    kill) ev "qvm-kill sys-whonix"; qvm-kill $SW; ev done; sleep 15; ev "qvm-start sys-whonix"; qvm-start $SW; ev "qvm-start returned rc=$?" ;;
    shutdown) ev "qvm-shutdown --force --wait sys-whonix"; qvm-shutdown --force --wait $SW; ev done; sleep 10; ev "qvm-start sys-whonix"; qvm-start $SW; ev "qvm-start returned rc=$?" ;;
    pause) ev "qvm-pause sys-whonix"; qvm-pause $SW; ev done; sleep 20; ev "qvm-unpause sys-whonix"; qvm-unpause $SW; ev done ;;
  esac
  sleep 60
  ev "ws still on the same boot: $(timeout 60 qvm-run -p -u root --no-autostart $WSQ 'uptime -s' </dev/null 2>&1 | tr -d '\n')"
  probe_stop $WSQ; sniff_stop; nftdump $SW after; netstate after $SW
  qr $SW 'journalctl -b --no-pager -o short-monotonic | grep -i -E "whonix-firewall|qubes-network|ip_forward|qubes-firewall" | head -40' > $D/sw-boot-order.txt 2>&1
  grep -n -E 'xennet_disconnect_backend|WARNING' /var/log/xen/console/guest-$WSQ.log | tail -n 4 > $D/ws-console-netfront.txt
  summ; }

TPL=e2e-u27-f44
t3_boot_case() { local tag=$1 flag=$2
  reset_topo
  newtest t3-boot-$tag; up_q $FWA $C1; restrict $C1
  rpm -q qubes-core-dom0 > $D/core-dom0-version.txt
  if [ "$flag" = fail ]; then qr $FWA 'touch /rw/config/u27-nft-fail-boot'; else qr $FWA 'rm -f /rw/config/u27-nft-fail-boot'; fi
  sniff_start; probe_start $C1 200; sleep 10
  ev "qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: $flag)"; qvm-shutdown --force --wait $FWA; ev done
  ev "qvm-start fwa"; qvm-start $FWA; ev "qvm-start returned"
  qr $FWA 'echo "== is-active qubes-firewall qubes-network"; systemctl is-active qubes-firewall qubes-network; echo "== ip_forward"; cat /proc/sys/net/ipv4/ip_forward; echo "== nft tables"; nft list tables; echo "== qubes-network unit"; systemctl cat qubes-network.service 2>/dev/null | grep -E "^# |Requires|After"; echo "== qubes-network status"; systemctl status qubes-network --no-pager 2>&1 | head -5' > $D/fwa-state-after-boot.txt 2>&1
  sleep 40
  if [ "$flag" = fail ]; then
    ev "flag off; systemctl restart qubes-firewall; systemctl start qubes-network"
    qr $FWA 'rm -f /rw/config/u27-nft-fail-boot; systemctl restart qubes-firewall; systemctl start qubes-network; systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward' > $D/fwa-recover.txt 2>&1; ev done
  fi
  sleep 20; probe_stop $C1; sniff_stop; nftdump $FWA after; summ; }
t3_fwrestart() { local tag=$1
  reset_topo
  newtest t3-fwrestart-$tag; up_q $FWA $C1; dropall $C1; sleep 3
  qr $FWA 'systemctl cat qubes-network.service 2>/dev/null | grep -E "^# |Requires"' > $D/fwa-network-unit.txt 2>&1
  sniff_start; probe_start $C1 60; sleep 8
  local k; for k in 1 2 3 4 5; do ev "systemctl restart qubes-firewall in fwa ($k/5)"; qr $FWA 'systemctl restart qubes-firewall'; ev "restart $k returned"; sleep 4; done
  qr $FWA 'systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward' > $D/fwa-state-after.txt 2>&1
  sleep 5; probe_stop $C1; sniff_stop; restrict $C1; summ; }
fix_install() {
  newtest fix-install
  qvm-check --running $TPL >/dev/null 2>&1 || qvm-start $TPL
  qr $TPL 'mkdir -p /etc/systemd/system/qubes-network.service.d; printf "[Unit]\nRequires=qubes-firewall.service\n" > /etc/systemd/system/qubes-network.service.d/50-require-qubes-firewall.conf; systemctl daemon-reload; cat /etc/systemd/system/qubes-network.service.d/50-require-qubes-firewall.conf; systemctl cat qubes-network.service | head -30' > $D/template-dropin.txt 2>&1
  ev "drop-in installed in $TPL"; qvm-shutdown --wait $TPL; ev "template shut down"; }
t2_fix_vpn() {
  reset_topo
  newtest t2fix-kill-e2e-u27-vpn; up_q $VPN $VC
  sniff_start; probe_start $VC 200; sleep 12
  ev "qvm-kill e2e-u27-vpn"; qvm-kill $VPN; ev done; sleep 15; ev "qvm-start e2e-u27-vpn"; qvm-start $VPN; ev "qvm-start returned"
  netstate after $VPN
  qr $VPN 'systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward; systemctl cat qubes-network.service | grep -E "^# |Requires"' > $D/vpn-units-after.txt 2>&1
  sleep 60; probe_stop $VC; sniff_stop; nftdump $VPN after; summ; }
t5_fwdisabled() {
  newtest t5-fwdisabled-e2e-u27-fwb
  qvm-service $FWB qubes-firewall off; qvm-shutdown --wait $FWB 2>/dev/null; qvm-start $FWB
  qr $FWB 'echo "== is-active qubes-firewall qubes-network"; systemctl is-active qubes-firewall qubes-network; echo "== ip_forward"; cat /proc/sys/net/ipv4/ip_forward; echo "== qubes-network unit"; systemctl cat qubes-network.service | grep -E "^# |Requires"; echo "== qubes-firewall status"; systemctl status qubes-firewall --no-pager 2>&1 | head -4' > $D/fwb-state.txt 2>&1
  qvm-service $FWB qubes-firewall --default; qvm-shutdown --wait $FWB; ev "fwb qubes-firewall service reset to default and shut down"; }

# --- revised 19:3xZ: exact patched unit file instead of a drop-in, transient ("once") failure arm, reverted arm
t3_boot_case() { local tag=$1 flag=$2
  reset_topo
  newtest t3-boot-$tag; up_q $FWA $C1; restrict $C1
  rpm -q qubes-core-dom0 > $D/core-dom0-version.txt
  case $flag in
    fail) qr $FWA 'touch /rw/config/u27-nft-fail-boot; rm -f /rw/config/u27-nft-fail-once' ;;
    once) qr $FWA 'rm -f /rw/config/u27-nft-fail-boot; touch /rw/config/u27-nft-fail-once' ;;
    *)    qr $FWA 'rm -f /rw/config/u27-nft-fail-boot /rw/config/u27-nft-fail-once' ;;
  esac
  sniff_start; probe_start $C1 200; sleep 10
  ev "qvm-shutdown --force --wait fwa (nft for qubes-firewall at next boot: $flag)"; qvm-shutdown --force --wait $FWA; ev done
  ev "qvm-start fwa"; qvm-start $FWA; ev "qvm-start returned"
  qr $FWA 'echo "== is-active qubes-firewall qubes-network"; systemctl is-active qubes-firewall qubes-network; echo "== ip_forward"; cat /proc/sys/net/ipv4/ip_forward; echo "== nft tables"; nft list tables; echo "== qubes-network unit"; systemctl cat qubes-network.service 2>/dev/null | grep -E "^# |Requires"; sha256sum /usr/lib/systemd/system/qubes-network.service; echo "== qubes-network status"; systemctl status qubes-network --no-pager 2>&1 | head -5' > $D/fwa-state-after-boot.txt 2>&1
  sleep 20
  qr $FWA 'echo "== +20 s: is-active qubes-firewall qubes-network"; systemctl is-active qubes-firewall qubes-network; echo "== ip_forward"; cat /proc/sys/net/ipv4/ip_forward; echo "== boot journal"; journalctl -b -u qubes-firewall -u qubes-network --no-pager -o short-monotonic | tail -n 25' > $D/fwa-state-plus20.txt 2>&1
  sleep 20
  case $flag in
    fail) ev "flag off; systemctl restart qubes-firewall; systemctl start qubes-network"
          qr $FWA 'rm -f /rw/config/u27-nft-fail-boot; systemctl restart qubes-firewall; systemctl start qubes-network; systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward' > $D/fwa-recover.txt 2>&1; ev done ;;
    once) ev "flag off; systemctl start qubes-network (no-op when it is already active)"
          qr $FWA 'rm -f /rw/config/u27-nft-fail-once; systemctl start qubes-network; systemctl is-active qubes-firewall qubes-network; cat /proc/sys/net/ipv4/ip_forward' > $D/fwa-recover.txt 2>&1; ev done ;;
  esac
  sleep 20; probe_stop $C1; sniff_stop; nftdump $FWA after; summ; }
fix_install() {
  newtest fix-install
  qvm-check --running $TPL >/dev/null 2>&1 || qvm-start $TPL
  push $TPL $T/qubes-network.service.patched
  qr $TPL 'f=/usr/lib/systemd/system/qubes-network.service; [ -e /root/qubes-network.service.stock ] || cp -p $f /root/qubes-network.service.stock; install -m 0644 /root/u27/qubes-network.service.patched $f; rm -rf /etc/systemd/system/qubes-network.service.d; systemctl daemon-reload; sha256sum /root/qubes-network.service.stock $f; echo "== rpm -V"; rpm -V qubes-core-agent-networking; echo "rpm-V-rc=$?"; echo "== diff stock patched"; diff -u /root/qubes-network.service.stock $f; echo "== systemctl cat"; systemctl cat qubes-network.service | head -12' > $D/template-patched-unit.txt 2>&1
  ev "patched qubes-network.service installed in $TPL"; qvm-shutdown --wait $TPL; ev "template shut down"; }
fix_revert() {
  newtest fix-revert
  qvm-check --running $TPL >/dev/null 2>&1 || qvm-start $TPL
  qr $TPL 'f=/usr/lib/systemd/system/qubes-network.service; install -m 0644 /root/qubes-network.service.stock $f; systemctl daemon-reload; sha256sum $f; echo "== rpm -V"; rpm -V qubes-core-agent-networking; echo "rpm-V-rc=$?"' > $D/template-reverted-unit.txt 2>&1
  ev "stock qubes-network.service restored in $TPL"; qvm-shutdown --wait $TPL; ev "template shut down"; }

# Whonix gateway kill/shutdown with a workstation that survives the netfront WARN (Whonix sets kernel.warn_limit=1,
# which panicked the workstation in t2w-*; a compromised workstation can lift it, as root)
t2_ws2() { local mode=$1
  up_q $SW $WSQ
  newtest t2w2-$mode-sys-whonix
  push $WSQ $T/probe.py
  qr $WSQ 'nft flush ruleset 2>/dev/null; iptables -F 2>/dev/null; iptables -P OUTPUT ACCEPT 2>/dev/null; sysctl -w kernel.panic_on_warn=0 kernel.panic_on_oops=0 kernel.warn_limit=0 kernel.oops_limit=0; nft list ruleset | wc -l; uptime -s' > $D/ws-compromise.txt 2>&1
  qr $SW 'cat /proc/sys/net/ipv4/ip_forward; systemctl is-active whonix-firewall qubes-network qubes-firewall 2>&1' > $D/sw-state-before.txt 2>&1
  sniff_start; probe_start $WSQ 200; sleep 12
  case $mode in
    kill) ev "qvm-kill sys-whonix"; qvm-kill $SW; ev done; sleep 15; ev "qvm-start sys-whonix"; qvm-start $SW; ev "qvm-start returned rc=$?" ;;
    shutdown) ev "qvm-shutdown --force --wait sys-whonix"; qvm-shutdown --force --wait $SW; ev done; sleep 10; ev "qvm-start sys-whonix"; qvm-start $SW; ev "qvm-start returned rc=$?" ;;
  esac
  sleep 60
  ev "ws still on the same boot: $(timeout 60 qvm-run -p -u root --no-autostart $WSQ 'uptime -s' </dev/null 2>&1 | tr -d '\n')"
  probe_stop $WSQ; sniff_stop; nftdump $SW after; netstate after $SW
  grep -n -E 'xennet_disconnect_backend|warned too often|Kernel panic' /var/log/xen/console/guest-$WSQ.log | tail -n 6 > $D/ws-console-netfront.txt
  summ; }
