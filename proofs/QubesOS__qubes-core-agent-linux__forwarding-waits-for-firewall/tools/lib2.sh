# EXP-U27-ver finding-02 functions (dom0), sourced by call.sh after lib.sh

f2_state() { vm $FW "bash $QT/fwstate.sh" > $R/$RUN/fw-state-$1.txt 2>&1; }

f2_setup() {
  RUN=$1
  perm_rules
  qvm-firewall $C1 list
  push_tools
  vm $FW "mkdir -p /usr/local/lib/python3.14/site-packages"
  timeout 60 qvm-run -p -u root $FW "cat > /usr/local/lib/python3.14/site-packages/sitecustomize.py" < $T/sitecustomize.py
  timeout 60 qvm-run -p -u root $FW "cat > $QT/fwstate.sh" < $T/fwstate.sh
  vm $FW "python3 -c 'import sys, sitecustomize; print(sitecustomize.__file__, sys.version.split()[0])'; head -n 1 /usr/bin/qubes-firewall; sha256sum /usr/local/lib/python3.14/site-packages/sitecustomize.py; rpm -qf /usr/lib/systemd/system/qubes-network.service /usr/lib/qubes/init/network-proxy-setup.sh; bash $QT/fwstate.sh | head -n 12"
}

stop2() {
  timeout 240 qvm-run -p -u root $UP "cat $QT/$RUN.pcap" > $R/$RUN/upstream.pcap < /dev/null
  sha256sum $R/$RUN/upstream.pcap > $R/$RUN/upstream.pcap.sha256
  timeout 120 qvm-run -p -u root $UP "cat $QT/$RUN.tcpdump.log; tcpdump -n -r $QT/$RUN.pcap 2>/dev/null | wc -l" > $R/$RUN/tcpdump.log < /dev/null
  tail -n 1 $R/$RUN/tcpdump.log > $R/$RUN/pcap-packets.txt
  timeout 120 qvm-run -p -u root $C1 "cat $QT/$RUN-probe.log" > $R/$RUN/probe-c1.log < /dev/null
  timeout 30 qvm-run -p -u root $C1 "pkill -f 'probe[.]py'" < /dev/null
  timeout 30 qvm-run -p -u root $UP "pkill -INT -x tcpdump; pkill -f 'sniff[.]py'; true" < /dev/null
  pkill -f 'stamp[.]py'
}

# boot the firewall qube with an injected start failure of qubes-firewall. MODE: always | once | none
f2_case() {
  RUN=$1; local mode=$2; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  snap rules
  case $mode in
    always|once) vm $FW "echo $mode > /rw/config/u27v-fail; sync" ;;
    *) vm $FW "rm -f /rw/config/u27v-fail; sync" ;;
  esac
  vm $FW "ls -la /rw/config/u27v-fail /usr/local/lib/python3.14/site-packages/sitecustomize.py 2>&1; cat /rw/config/u27v-fail 2>/dev/null" > $R/$RUN/injector.txt 2>&1
  f2_state before
  start_capture; start_probe
  ev "before: firewall qube running normally, client sending"
  sleep 8
  ev "shutting the firewall qube down"
  timeout 200 qvm-shutdown --wait --force $FW > /dev/null 2>&1 || timeout 60 qvm-kill $FW
  ev "starting the firewall qube (injected qubes-firewall start failure: $mode)"
  timeout 500 qvm-start $FW
  ev "qvm-start returned rc=$?"
  f2_state after-boot
  sleep 20
  f2_state plus20
  sleep 20
  f2_state plus40
  ev "end of the failure window"
  vm $FW "rm -f /rw/config/u27v-fail; systemctl reset-failed qubes-firewall qubes-network 2>/dev/null; systemctl restart qubes-firewall; systemctl start qubes-network; sleep 3; true"
  ev "repaired: flag removed, qubes-firewall restarted, qubes-network started"
  f2_state after-repair
  sleep 12
  ev "observation end"
  stop2
  ev "collected"
}

# install one variant of the two files into the template clone and restart the firewall qube and the client on it
f2_install() {
  RUN=$1; local which=$2 d=/root/completion-20261212/EXP-U27-ver/f2
  for q in $C1 $FW; do qvm-check --running $q > /dev/null 2>&1 && { timeout 150 qvm-shutdown --wait --force $q > /dev/null 2>&1 || timeout 60 qvm-kill $q; }; done
  timeout 500 qvm-start $TPL; echo "template start rc=$?"
  timeout 60 qvm-run -p -u root $TPL "cat > /root/tplstate.sh" < $T/tplstate.sh
  vm $TPL "bash /root/tplstate.sh before-$which"
  timeout 60 qvm-run -p -u root $TPL "cat > /usr/lib/systemd/system/qubes-network.service" < $d/$which-qubes-network.service
  timeout 60 qvm-run -p -u root $TPL "cat > /usr/lib/qubes/init/network-proxy-setup.sh" < $d/$which-network-proxy-setup.sh
  vm $TPL "bash /root/tplstate.sh after-$which; sync"
  timeout 300 qvm-shutdown --wait $TPL; echo "template shutdown rc=$?"
  for q in $FW $C1; do timeout 500 qvm-start $q; echo "start $q rc=$?"; done
  sleep 5
  vm $FW "bash $QT/fwstate.sh | head -n 12"
}

# behaviour the changed path also serves, on a normally booted firewall qube
f2_mkw() {
  RUN=$1; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  start_capture; start_probe
  f2_state 0-normal
  ev "0 normal: both services up"; sleep 8
  ev "1 systemctl restart qubes-firewall"
  vm $FW "systemctl restart qubes-firewall; sleep 2"; f2_state 1-after-restart; sleep 6
  ev "2 systemctl reload qubes-firewall"
  vm $FW "systemctl reload qubes-firewall; sleep 1"; f2_state 2-after-reload; sleep 6
  ev "3 crash: kill -9 of the qubes-firewall main process"
  vm $FW "bash $QT/killfw.sh"; sleep 2; f2_state 3a-just-after-crash; sleep 9; f2_state 3b-after-auto-restart
  ev "3 after the automatic restart"; sleep 6
  ev "4 rule change while running: accept 198.51.100.78 added"
  qvm-firewall $C1 add --before 0 accept dst4=198.51.100.78/32; sleep 7
  ev "4 rule removed again"
  qvm-firewall $C1 del --rule-no 0; sleep 7
  ev "5 systemctl stop qubes-firewall (stopped by hand)"
  vm $FW "systemctl stop qubes-firewall; sleep 1"; f2_state 5a-stopped; sleep 8
  ev "5 systemctl start qubes-firewall"
  vm $FW "systemctl start qubes-firewall; sleep 2"; f2_state 5b-started-again; sleep 8
  ev "observation end"
  stop2
  ev "collected"
}

# a net qube with the qubes-firewall service turned off must still forward (by configuration, without rules)
f2_disabled() {
  RUN=$1; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  qvm-features $FW service.qubes-firewall ''
  qvm-features $FW | grep -i firewall > $R/$RUN/features.txt 2>&1
  start_capture; start_probe
  ev "0 before: firewall qube running normally"; sleep 5
  ev "shutting the firewall qube down"
  timeout 200 qvm-shutdown --wait --force $FW > /dev/null 2>&1 || timeout 60 qvm-kill $FW
  ev "starting the firewall qube with the qubes-firewall service turned off"
  timeout 500 qvm-start $FW; ev "qvm-start returned rc=$?"
  f2_state disabled-after-boot; sleep 15; f2_state disabled-plus15
  ev "observation end"
  qvm-features --unset $FW service.qubes-firewall
  timeout 200 qvm-shutdown --wait --force $FW > /dev/null 2>&1 || timeout 60 qvm-kill $FW
  timeout 500 qvm-start $FW; sleep 4
  f2_state restored
  ev "service flag restored, firewall qube restarted"
  stop2
  ev "collected"
}

# what a restart of qubes-network does while qubes-firewall was stopped by hand, and what starting the firewall then does
f2_netrestart() {
  RUN=$1; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  start_capture; start_probe
  f2_state 0-normal
  ev "0 normal: both services up"; sleep 8
  ev "1 systemctl stop qubes-firewall (stopped by hand)"
  vm $FW "systemctl stop qubes-firewall; sleep 1"; f2_state 1-stopped; sleep 6
  ev "2 systemctl restart qubes-network while qubes-firewall is stopped"
  vm $FW "systemctl restart qubes-network; echo rc=\$?; sleep 1" > $R/$RUN/restart-network.txt 2>&1; f2_state 2-network-restarted; sleep 8
  ev "3 systemctl start qubes-firewall"
  vm $FW "systemctl start qubes-firewall; echo rc=\$?; sleep 1" > $R/$RUN/start-firewall.txt 2>&1; f2_state 3a-firewall-started; sleep 9; f2_state 3b-ten-seconds-later; sleep 4
  ev "observation end"
  vm $FW "systemctl reset-failed qubes-network 2>/dev/null; systemctl start qubes-network; true"
  f2_state restored
  stop2
  ev "collected"
}
