#!/bin/bash
# EXP-11352-ORDER dom0 driver (perf3bm, shared bare-metal Qubes OS 4.3.2).
# usage: run.sh FUNCTION [ARGS...]   (see the case functions below)
B=/root/e2e/EXP-11352-ORDER; R=$B/runs; T=$B/tools
TPL=e2e-11352o-tpl; UP=e2e-11352o-up; FW=e2e-11352o-fw; FW2=e2e-11352o-fw2
DVM=e2e-11352o-dvm; DFW=e2e-11352o-dfw; C1=e2e-11352o-c1
mkdir -p "$R"

ev() { local l; l="$(date +%s.%3N) $(date -u +%T.%3N) ${RUN:-setup} $*"; echo "$l" >> "$R/all-events.log"; [ -n "$RUN" ] && echo "$l" >> "$R/$RUN/events.log"; echo "$l"; }
vmr() { local q=$1; shift; timeout 120 qvm-run -p -u root "$q" "$*" < /dev/null; }
running() { qvm-check --quiet --running "$1" 2>/dev/null; }
halt() { for q in "$@"; do running "$q" && { timeout 120 qvm-shutdown --wait --force "$q" > /dev/null 2>&1 || timeout 60 qvm-kill "$q" > /dev/null 2>&1; }; done; for q in "$@"; do while running "$q"; do sleep 0.5; done; done; true; }
newrun() { RUN=$1; rm -rf "${R:?}/$RUN"; mkdir -p "$R/$RUN"; ev "=== run $RUN: $2"; echo "qubesd $(systemctl show qubesd -p ActiveEnterTimestampMonotonic -p ActiveEnterTimestamp | tr '\n' ' ')" >> "$R/$RUN/env.txt"; }
endrun() { echo "qubesd-after $(systemctl show qubesd -p ActiveEnterTimestampMonotonic -p ActiveEnterTimestamp | tr '\n' ' ')" >> "$R/$RUN/env.txt"; ev "=== end $RUN"; RUN=; }

rules_strict() {
  qvm-firewall $C1 reset; qvm-firewall $C1 del accept
  qvm-firewall $C1 add accept dst4=203.0.113.10/32 proto=udp dstports=9999
  qvm-firewall $C1 add drop
}
rules_open() { qvm-firewall $C1 reset; }

setup() {
  RUN=; ev "setup start"
  qvm-check --quiet $TPL 2>/dev/null || qvm-clone fedora-44-xfce $TPL
  timeout 300 qvm-start $TPL
  vmr $TPL "mkdir -p /usr/libexec/e2e-11352"
  timeout 60 qvm-run -p -u root $TPL "cat > /usr/libexec/e2e-11352/probe.py" < $T/probe.py
  timeout 60 qvm-run -p -u root $TPL "cat > /etc/systemd/system/e2e-probe.service" < $T/e2e-probe.service
  vmr $TPL "chmod 755 /usr/libexec/e2e-11352/probe.py; systemctl enable e2e-probe.service 2>&1; systemctl is-enabled e2e-probe.service"
  vmr $TPL 'echo "== template"; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent qubes-core-agent-networking qubes-core-qubesdb qubes-core-qrexec-vm nftables systemd kernel 2>&1 | tr "\n" " "; echo; echo "rpm -V: [$(rpm -V qubes-core-agent qubes-core-agent-networking qubes-core-qubesdb 2>&1 | tr "\n" " ")]"; sha256sum /usr/lib/systemd/system/qubes-firewall.service /usr/lib/systemd/system/qubes-network.service /usr/lib/qubes/init/network-proxy-setup.sh /usr/lib/qubes/init/network-proxy-stop.sh /usr/lib/python3*/site-packages/qubesagent/firewall.py /usr/lib/systemd/system/qubes-db.service; echo "== sysctl files mentioning forwarding:"; grep -rsn -E "ip_forward|forwarding" /etc/sysctl.conf /etc/sysctl.d /usr/lib/sysctl.d /run/sysctl.d || echo none; echo "== unit ordering"; for u in qubes-firewall qubes-network qubes-db systemd-user-sessions qubes-qrexec-agent xendriverdomain qubes-iptables; do echo "-- $u"; systemctl show -p Type -p After -p Before -p Requires -p Wants -p DefaultDependencies -p ExecStop -p Restart -p RestartUSec $u.service; done' > $R/template-env.txt 2>&1
  timeout 120 qvm-shutdown --wait $TPL
  for q in $UP $FW $FW2 $DVM $C1; do qvm-check --quiet $q 2>/dev/null || qvm-create -C AppVM -t $TPL -l orange $q; done
  qvm-check --quiet $DFW 2>/dev/null || { qvm-prefs $DVM template_for_dispvms True; qvm-create -C DispVM -t $DVM -l orange $DFW; }
  qvm-prefs $DVM template_for_dispvms True
  qvm-prefs $UP provides_network True; qvm-prefs $UP netvm ''
  for q in $FW $FW2 $DFW; do qvm-prefs $q provides_network True; qvm-prefs $q netvm $UP; done
  qvm-prefs $DVM netvm ''
  qvm-prefs $C1 netvm $FW
  qvm-service $C1 e2e-probe on
  for q in $UP $FW $FW2 $DVM $DFW $C1; do qvm-prefs $q memory 400; qvm-prefs $q maxmem 1500; done
  rules_strict
  timeout 300 qvm-start $UP
  timeout 60 qvm-run -p -u root $UP "cat > /root/sniff.py" < $T/sniff.py
  for q in $FW $FW2; do
    timeout 300 qvm-start $q
    vmr $q "mkdir -p /rw/config/qubes-firewall.d"
    timeout 60 qvm-run -p -u root $q "cat > /rw/config/qubes-firewall.d/50-e2e-slow-start" < $T/50-e2e-slow-start
    vmr $q "chmod 644 /rw/config/qubes-firewall.d/50-e2e-slow-start; ls -la /rw/config/qubes-firewall.d"
  done
  timeout 300 qvm-start $C1
  timeout 60 qvm-run -p -u root $C1 "cat > /rw/stress.py" < $T/stress.py
  for q in $UP $FW $FW2 $C1; do echo "== $q $(qvm-prefs $q klass) template=$(qvm-prefs $q template) netvm=$(qvm-prefs $q netvm) ip=$(qvm-prefs $q ip) provides_network=$(qvm-prefs $q provides_network)"; vmr $q 'cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent qubes-core-agent-networking | tr "\n" " "; echo; systemctl is-active qubes-firewall qubes-network e2e-probe | tr "\n" " "; echo; cat /proc/sys/net/ipv4/ip_forward'; done > $R/qubes-env.txt 2>&1
  qvm-firewall $C1 list >> $R/qubes-env.txt 2>&1
  { rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-admin-client qubes-core-qrexec-dom0 xen-runtime libvirt-daemon-driver-libxl 2>&1 | tr '\n' ' '; echo; uname -r; cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run 2>/dev/null | sed 's/^/ksm_run=/'; echo "rpm -V qubes-core-dom0: [$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr '\n' ' ')]"; } > $R/dom0-env.txt 2>&1
  ev "setup done"
}

observer_start() {
  RUN=; running $UP || timeout 300 qvm-start $UP
  vmr $UP "pkill -x tcpdump; pkill -f 'sniff[.]py'; sleep 0.3; setsid nohup tcpdump -n -i any -Q in -U -w /home/user/session-\$(date +%s).pcap 'udp port 53531 or udp port 9999 or (tcp dst port 80 and dst host 198.51.100.77)' > /home/user/tcpdump.log 2>&1 < /dev/null & sleep 0.5; pgrep -x tcpdump > /dev/null && echo tcpdump-running"
  (setsid nohup sh -c "qvm-run -p -u root $UP 'exec python3 -u /root/sniff.py' 2>> $R/sniff.err < /dev/null | python3 -u $T/stamp.py >> $R/arrivals.log" > /dev/null 2>&1 < /dev/null &)
  sleep 2; tail -n 2 $R/arrivals.log
}

fw_state() {  # FW TAG: snapshot of the firewall qube's forwarding path and its boot timeline
  local q=$1 tag=$2
  running "$q" || { echo "$q not running" > "$R/$RUN/fw-$tag.txt"; return; }
  vmr "$q" 'echo "boot_id $(cat /proc/sys/kernel/random/boot_id) clock $(date +%s.%3N)"; echo "ip_forward=$(cat /proc/sys/net/ipv4/ip_forward)"; systemctl is-active qubes-firewall qubes-network | tr "\n" " "; echo; systemctl show qubes-firewall -p NRestarts -p MainPID -p ExecMainStartTimestamp; nft list tables; for v in /sys/class/net/vif*; do [ -e "$v" ] && echo "${v##*/} rx=$(cat $v/statistics/rx_packets) tx=$(cat $v/statistics/tx_packets)"; done; echo "--- journal"; journalctl -b -o short-iso-precise --no-pager -u qubes-iptables -u qubes-antispoof -u qubes-firewall -u qubes-network -u xendriverdomain -u qubes-qrexec-agent -u qubes-network-uplink@eth0 | grep -v -E "^-- " | tail -n 60; echo "--- kernel vif/netback"; journalctl -k -b -o short-iso-precise --no-pager | grep -i -E "vif|netback" | tail -n 20; echo "--- slow-start log"; cat /run/e2e-slow-start.log 2>/dev/null | head -n 40' > "$R/$RUN/fw-$tag.txt" 2>&1
  echo "dom0 clock at collection $(date +%s.%3N)" >> "$R/$RUN/fw-$tag.txt"
}
probe_log() { running $C1 && vmr $C1 "cat /run/e2e-probe.log" > "$R/$RUN/probe-$1.log" 2>&1; }
console_tail() { tail -n "${2:-80}" "/var/log/xen/console/guest-$1.log" > "$R/$RUN/console-$1.txt" 2>&1; }

# Start-up: the client is started while its firewall qube boots. qubesd starts the
# client right away when the firewall qube's domain already exists
# (qubesvm.py:1453-1460), so the client attaches early.
case_early() {  # RUN FWQ DELAY: start FWQ, wait until its domain exists, wait DELAY s, start the client
  local run=$1 fwq=$2 delay=$3
  newrun "$run" "client started ${delay}s after the domain of $fwq exists (firewall qube booting)"
  halt $C1 $FW $FW2 $DFW
  [ "$(qvm-prefs $C1 netvm)" = "$fwq" ] || qvm-prefs $C1 netvm "$fwq"
  ev "qvm-start $fwq (background)"
  (timeout 300 qvm-start "$fwq" > "$R/$RUN/fwstart.txt" 2>&1; echo "rc=$?" >> "$R/$RUN/fwstart.txt"; ev "qvm-start $fwq returned $(tail -n1 $R/$RUN/fwstart.txt)") &
  until xl domid "$fwq" > /dev/null 2>&1; do sleep 0.02; done
  ev "domain of $fwq exists (xl domid $(xl domid $fwq)), state $(qvm-ls --raw-data --fields STATE $fwq)"
  sleep "$delay"
  ev "qvm-start client (firewall qube state $(qvm-ls --raw-data --fields STATE $fwq))"
  timeout 300 qvm-start $C1 > "$R/$RUN/c1start.txt" 2>&1; ev "qvm-start client returned rc=$? $(head -c 300 $R/$RUN/c1start.txt)"
  wait
  sleep 35
  fw_state "$fwq" end; probe_log end
  ev "window end"
  endrun
}

case_start_during_shutdown() {  # RUN DELAY: firewall qube shutting down (no clients), client started DELAY s later
  local run=$1 delay=$2
  newrun "$run" "client started ${delay}s after qvm-shutdown of the firewall qube"
  halt $C1
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || qvm-prefs $C1 netvm $FW
  running $FW || timeout 300 qvm-start $FW
  sleep 3
  ev "qvm-shutdown --wait firewall qube (background)"
  (timeout 200 qvm-shutdown --wait $FW > "$R/$RUN/fwshutdown.txt" 2>&1; ev "qvm-shutdown returned rc=$?") &
  sleep "$delay"
  ev "qvm-start client (firewall qube state $(qvm-ls --raw-data --fields STATE $FW))"
  timeout 300 qvm-start $C1 > "$R/$RUN/c1start.txt" 2>&1; ev "qvm-start client returned rc=$? $(head -c 300 $R/$RUN/c1start.txt)"
  wait
  ev "states: client $(qvm-ls --raw-data --fields STATE $C1), firewall qube $(qvm-ls --raw-data --fields STATE $FW)"
  sleep 10
  console_tail $FW 120
  ev "qvm-start firewall qube again (client running)"
  timeout 300 qvm-start $FW > /dev/null 2>&1; ev "qvm-start firewall qube returned rc=$?"
  sleep 25
  fw_state $FW end; probe_log end
  ev "window end"
  endrun
}

stop_and_restart() {  # RUN METHOD: client running and sending; stop the firewall qube by METHOD, start it again
  local run=$1 method=$2
  newrun "$run" "firewall qube stopped by '$method' while the client is running"
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || { halt $C1; qvm-prefs $C1 netvm $FW; }
  running $FW || timeout 300 qvm-start $FW
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  fw_state $FW before
  sleep 3
  ev "stop: $method"
  case $method in
    plain) timeout 120 qvm-shutdown --wait $FW > "$R/$RUN/stop.txt" 2>&1; ev "qvm-shutdown (plain) rc=$? $(head -c 300 $R/$RUN/stop.txt)";;
    force) timeout 200 qvm-shutdown --wait --force $FW > "$R/$RUN/stop.txt" 2>&1; ev "qvm-shutdown --force rc=$?";;
    guest) timeout 30 qvm-run -u root $FW "systemctl poweroff" > "$R/$RUN/stop.txt" 2>&1; ev "poweroff requested inside the firewall qube rc=$?"; while running $FW; do sleep 0.2; done; ev "firewall qube halted";;
    kill) timeout 60 qvm-kill $FW > "$R/$RUN/stop.txt" 2>&1; ev "qvm-kill rc=$?";;
    both) timeout 200 qvm-shutdown --wait --force $C1 $FW > "$R/$RUN/stop.txt" 2>&1; ev "qvm-shutdown --force client+firewall qube rc=$?";;
  esac
  ev "states: client $(qvm-ls --raw-data --fields STATE $C1), firewall qube $(qvm-ls --raw-data --fields STATE $FW)"
  console_tail $FW 150
  [ "$method" = plain ] && { sleep 5; probe_log end; ev "window end"; endrun; return; }
  sleep 5
  ev "start again"
  if [ "$method" = both ]; then
    timeout 300 qvm-start $C1 > /dev/null 2>&1; ev "qvm-start client (starts the firewall qube first) rc=$?"
  else
    timeout 300 qvm-start $FW > /dev/null 2>&1; ev "qvm-start firewall qube rc=$?"
  fi
  sleep 25
  fw_state $FW end; probe_log end
  ev "window end"
  endrun
}

runtime_case() {  # RUN restart|reload|sigkill|exception
  local run=$1 kind=$2 ip; ip=$(qvm-prefs $C1 ip)
  newrun "$run" "run time: $kind"
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || { halt $C1; qvm-prefs $C1 netvm $FW; }
  running $FW || timeout 300 qvm-start $FW
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  fw_state $FW before; sleep 3
  case $kind in
    restart) for i in 1 2 3 4 5; do ev "systemctl restart qubes-firewall #$i"; vmr $FW "systemctl restart qubes-firewall"; sleep 2; done;;
    reload) for i in $(seq 10); do ev "systemctl reload qubes-firewall #$i"; vmr $FW "systemctl reload qubes-firewall"; sleep 1; done;;
    sigkill) for i in 1 2 3; do ev "SIGKILL to qubes-firewall #$i"; vmr $FW "systemctl kill -s KILL qubes-firewall"; sleep 9; vmr $FW "systemctl is-active qubes-firewall; nft list tables | tr '\n' ' '" >> "$R/$RUN/states.txt"; done;;
    exception) ev "malformed rule written into the firewall qube's local QubesDB"
      vmr $FW "qubesdb-write /qubes-firewall/$ip/0000 'action=accept junk' && qubesdb-write /qubes-firewall/$ip ''"
      for i in 1 2 3 4 5 6; do sleep 5; vmr $FW "date +%s.%3N; systemctl show qubes-firewall -p NRestarts -p ActiveState -p SubState; nft list tables | tr '\n' ' '; echo" >> "$R/$RUN/states.txt"; done
      ev "rules rewritten from dom0"; rules_strict; sleep 10;;
  esac
  sleep 5
  fw_state $FW end; probe_log end
  vmr $FW "journalctl -b -o short-iso-precise --no-pager -u qubes-firewall | tail -n 80" > "$R/$RUN/fw-journal.txt" 2>&1
  ev "window end"
  endrun
}

switch_fresh() {  # RUN: the client moves to a firewall qube that never had it (fw2 restarted first)
  local run=$1
  newrun "$run" "netvm change to a firewall qube that never served the client"
  running $FW || timeout 300 qvm-start $FW
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || { qvm-prefs $C1 netvm $FW; }
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  halt $FW2; timeout 300 qvm-start $FW2; sleep 3
  fw_state $FW2 before
  ev "qvm-prefs client netvm fw2"; qvm-prefs $C1 netvm $FW2; ev "qvm-prefs returned rc=$?"
  sleep 15
  fw_state $FW2 end; probe_log end
  ev "qvm-prefs client netvm fw"; qvm-prefs $C1 netvm $FW; sleep 5
  ev "window end"
  endrun
}

switch_stale() {  # RUN: the client returns to a firewall qube that still holds its old (open) rules
  local run=$1
  newrun "$run" "netvm change back to a firewall qube that holds the client's old open rules"
  running $FW || timeout 300 qvm-start $FW
  running $FW2 || timeout 300 qvm-start $FW2
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || qvm-prefs $C1 netvm $FW
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  ev "rules open (accept all) while on fw"; rules_open; sleep 4
  ev "qvm-prefs client netvm fw2"; qvm-prefs $C1 netvm $FW2; sleep 4
  ev "rules strict while on fw2"; rules_strict; sleep 4
  vmr $FW "nft list chain ip qubes-firewall qbs-$(qvm-prefs $C1 ip | tr . -)" > "$R/$RUN/fw-stale-chain.txt" 2>&1
  ev "qvm-prefs client netvm fw (fw still holds the open rules)"; qvm-prefs $C1 netvm $FW; ev "qvm-prefs returned rc=$?"
  sleep 10
  vmr $FW "nft list chain ip qubes-firewall qbs-$(qvm-prefs $C1 ip | tr . -)" > "$R/$RUN/fw-chain-after.txt" 2>&1
  fw_state $FW end; probe_log end
  ev "window end"
  endrun
}

stress_case() {  # RUN: a client tries to make qubes-firewall fail while its rules change
  local run=$1
  newrun "$run" "client stress while rules change"
  running $FW || timeout 300 qvm-start $FW
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || { halt $C1; qvm-prefs $C1 netvm $FW; }
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  ev "rules open"; rules_open; sleep 3
  fw_state $FW before
  ev "stress 40 s (background)"
  (timeout 120 qvm-run -p -u root $C1 "python3 -u /rw/stress.py 40" > "$R/$RUN/stress-out.txt" 2>&1; ev "stress finished") &
  sleep 20
  for i in 1 2 3; do ev "rules strict #$i"; rules_strict; sleep 3; ev "rules open #$i"; rules_open; sleep 3; done
  wait
  ev "rules strict (final)"; rules_strict; sleep 5
  fw_state $FW end; probe_log end
  vmr $FW "journalctl -b -o short-iso-precise --no-pager -u qubes-firewall | tail -n 80; echo; echo tracebacks=\$(journalctl -b --no-pager -u qubes-firewall | grep -c Traceback)" > "$R/$RUN/fw-journal.txt" 2>&1
  ev "window end"
  endrun
}

"$@"
