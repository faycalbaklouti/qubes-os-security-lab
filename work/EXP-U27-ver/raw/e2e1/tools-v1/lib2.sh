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
