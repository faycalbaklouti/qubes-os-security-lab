# RESUBMIT-V3-core-admin dom0 test functions. Used through call.sh: call.sh FUNCTION RUN [ARGS...]
B=/root/completion-20261212/RESUBMIT-V3-core-admin; R=$B/runs; T=$B/tools
UP=e2e-rv3ca-up; FW=e2e-rv3ca-fw; C1=e2e-rv3ca-c1; TPL=e2e-rv3ca-tpl
QT=/home/user/rv3ca

ev() { echo "$(date +%s.%3N) $(date -u +%T.%3N) $*" | tee -a "$R/$RUN/events.log"; }
clk() { python3 "$T/clocks.py" "$@" >> "$R/$RUN/clocks.log"; }
vm() { local q=$1; shift; timeout 120 qvm-run -p -u root "$q" "$*" < /dev/null; }

push_tools() {
  for q in $UP $FW $C1; do
    vm $q "mkdir -p $QT && chmod 777 $QT"
    for f in probe.py sniff.py nftwatch.py; do timeout 60 qvm-run -p -u root $q "cat > $QT/$f" < $T/$f; done
    vm $q "ls -la $QT | tail -n +2 | wc -l"
  done
}

env_record() {
  {
    echo "run $RUN  $(date -u +%FT%TZ)  dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)  lab lab-rv3ca on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0"
    rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-runtime systemd | tr '\n' ' '; echo; uname -r
    sha256sum /usr/lib/python3.13/site-packages/qubes/api/internal.py /usr/lib/python3.13/site-packages/qubes/firewall.py
    echo "rpm -V qubes-core-dom0 (without __pycache__ and /var/run/qubes): [$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr '\n' ' ')]"
    for q in $UP $FW $C1; do
      echo "--- $q: template $(qvm-prefs $q template) ip $(qvm-prefs $q ip) netvm $(qvm-prefs $q netvm) virt_mode $(qvm-prefs $q virt_mode)"
      vm $q 'cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent qubes-core-agent-networking nftables systemd | tr "\n" " "; echo; sha256sum /usr/lib/systemd/system/qubes-network.service /usr/lib/systemd/system/qubes-firewall.service; echo "qubes-firewall/qubes-network: $(systemctl is-active qubes-firewall qubes-network | tr "\n" " ") ip_forward $(cat /proc/sys/net/ipv4/ip_forward)"' 2>&1
    done
  } > $R/$RUN/env.txt 2>&1
}

perm_rules() {
  qvm-firewall $C1 reset
  qvm-firewall $C1 del accept
  qvm-firewall $C1 add accept dst4=203.0.113.10/32 proto=udp dstports=9999
  qvm-firewall $C1 add drop
}

start_capture() {
  vm $UP "pkill -x tcpdump; pkill -f 'sniff[.]py'; sleep 0.3; setsid nohup tcpdump -n -i any -Q in -U -w $QT/$RUN.pcap 'udp port 53531 or udp port 9999 or (tcp dst port 80 and dst host 198.51.100.77)' > $QT/$RUN.tcpdump.log 2>&1 < /dev/null & sleep 0.5; pgrep -x tcpdump > /dev/null && echo tcpdump-running"
  (setsid nohup sh -c "qvm-run -p -u root $UP 'exec python3 -u $QT/sniff.py' 2>> $R/$RUN/sniff.err < /dev/null | python3 -u $T/stamp.py >> $R/$RUN/arrivals.log" > /dev/null 2>&1 < /dev/null &)
}

start_probe() {
  timeout 60 qvm-run -p -u user $C1 "pkill -f 'probe[.]py'; sleep 0.2; setsid nohup python3 -u $QT/probe.py c1 0.1 $QT/$RUN-probe.log > /dev/null 2>&1 < /dev/null & sleep 0.5; pgrep -f 'probe[.]py' > /dev/null && echo probe-running" < /dev/null
}

start_watchers() {
  local ip chain
  ip=$(qvm-prefs $C1 ip); chain=qbs-$(echo $ip | tr . -)
  (setsid nohup python3 -u $T/qdbwatch.py $FW $ip $R/$RUN/qdbwatch.log > /dev/null 2>&1 < /dev/null &)
  (setsid nohup bash $T/fwlistwatch.sh $C1 $R/$RUN/fwlistwatch.log > /dev/null 2>&1 < /dev/null &)
  (setsid nohup python3 -u $T/tick.py $R/$RUN/tick.log > /dev/null 2>&1 < /dev/null &)
  (setsid nohup sh -c "qvm-run -p -u root $FW 'exec python3 -u $QT/nftwatch.py $chain' 2>> $R/$RUN/nftwatch.err < /dev/null | python3 -u $T/stamp.py >> $R/$RUN/nftwatch.log" > /dev/null 2>&1 < /dev/null &)
}

stop_all() {
  pkill -f 'qdbwatch[.]py'; pkill -f 'fwlistwatch[.]sh'; pkill -f 'tick[.]py'
  timeout 240 qvm-run -p -u root $UP "cat $QT/$RUN.pcap" > $R/$RUN/upstream.pcap < /dev/null
  sha256sum $R/$RUN/upstream.pcap > $R/$RUN/upstream.pcap.sha256
  timeout 120 qvm-run -p -u root $UP "cat $QT/$RUN.tcpdump.log; tcpdump -n -r $QT/$RUN.pcap 2>/dev/null | wc -l" > $R/$RUN/tcpdump.log < /dev/null
  tail -n 1 $R/$RUN/tcpdump.log > $R/$RUN/pcap-packets.txt
  timeout 120 qvm-run -p -u root $C1 "cat $QT/$RUN-probe.log" > $R/$RUN/probe-c1.log < /dev/null
  timeout 30 qvm-run -p -u root $C1 "pkill -f 'probe[.]py'" < /dev/null
  timeout 30 qvm-run -p -u root $UP "pkill -INT -x tcpdump; pkill -f 'sniff[.]py'; true" < /dev/null
  timeout 30 qvm-run -p -u root $FW "pkill -f 'nftwatch[.]py'" < /dev/null
  pkill -f 'stamp[.]py'
}

snap() {
  local ip; ip=$(qvm-prefs $C1 ip)
  qvm-firewall $C1 list > $R/$RUN/qvm-firewall-$1.txt 2>&1
  qvm-firewall --raw $C1 list > $R/$RUN/qvm-firewall-$1.raw 2>&1
  qubesdb-multiread -d $FW /qubes-firewall/$ip/ > $R/$RUN/qubesdb-fw-$1.txt 2>&1
  stat -c '%n mtime=%y size=%s' /var/lib/qubes/appvms/e2e-rv3ca-*/firewall.xml > $R/$RUN/firewall-xml-$1.txt 2>&1
}

# finding-01: temporary rules, then a system suspend that outlasts rule A
f1_prep() {
  RUN=$1; local ta=$2 tb=$3 gap=$4; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  perm_rules; snap permanent
  start_capture; start_probe; start_watchers
  ev "baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)"
  sleep 15
  qvm-firewall $C1 add --before 0 accept dst4=198.51.100.78/32 expire=+$tb
  qvm-firewall $C1 add --before 0 accept expire=+$ta
  snap with-temp
  sed -n '1s/.*expire=\([0-9]*\).*/\1/p' $R/$RUN/qvm-firewall-with-temp.raw > $R/$RUN/endA
  sed -n '2s/.*expire=\([0-9]*\).*/\1/p' $R/$RUN/qvm-firewall-with-temp.raw > $R/$RUN/endB
  echo $(( $(cat $R/$RUN/endA) + gap )) > $R/$RUN/wakeat
  ev "temporary rules added: A = accept (everything) until $(cat $R/$RUN/endA), B = accept 198.51.100.78 until $(cat $R/$RUN/endB); planned wake-up at $(cat $R/$RUN/wakeat)"
  clk "temporary rules added"
  cat $R/$RUN/endA $R/$RUN/endB $R/$RUN/wakeat | tr '\n' ' '; echo
}

f1_suspend() {
  RUN=$1
  snap before-suspend
  clk "before suspend"
  rtcwake -m no -u -t $(cat $R/$RUN/wakeat) >> $R/$RUN/rtcwake.txt 2>&1
  cat /sys/class/rtc/rtc0/wakealarm >> $R/$RUN/rtcwake.txt 2>&1
  ev "suspend requested (systemctl suspend), RTC alarm set for $(cat $R/$RUN/wakeat)"
  (setsid nohup bash -c "sleep 2; systemctl suspend" > /dev/null 2>&1 < /dev/null &)
  echo suspend-requested
}

f1_post() {
  RUN=$1; local post=$2 wa=$3
  ev "dom0 reachable after resume"
  clk "after resume"
  snap after-resume
  qvm-ls --raw-data --fields NAME,STATE | grep e2e-rv3ca > $R/$RUN/states-after-resume.txt 2>&1
  if [ -n "$wa" ] && [ "$wa" != 0 ]; then
    sleep $wa
    ev "workaround: qvm-firewall --reload $C1"
    qvm-firewall --reload $C1 > $R/$RUN/workaround.txt 2>&1; echo "rc=$?" >> $R/$RUN/workaround.txt
    sleep 3; snap after-workaround
    sleep $(( post - wa ))
  else
    sleep $post
  fi
  ev "observation end"
  clk "observation end"
  snap end
  journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep > $R/$RUN/journal-suspend.txt 2>&1
  journalctl -b -o short-precise --no-pager -u qubesd | grep -i "firewall" | tail -n 30 > $R/$RUN/journal-qubesd-firewall.txt 2>&1
  tail -n 20 /var/log/qubes/vm-e2e-rv3ca-bad.log > $R/$RUN/vm-e2e-rv3ca-bad.log.txt 2>&1
  journalctl -b -o short-precise --no-pager -k | grep -E "PM: suspend|ACPI: PM: (Preparing|Waking)|Freezing|Restarting tasks|xen.*suspend|Suspending|Resuming" | tail -40 > $R/$RUN/journal-kernel-pm.txt 2>&1
  stop_all
  ev "collected"
}

# temporary rules without any suspend (must keep working: they end at their end time)
f1_plain() {
  RUN=$1; local ta=$2 tb=$3
  f1_prep $RUN $ta $tb 0
  sleep $(( tb + 25 ))
  ev "observation end"; clk "observation end"; snap end
  stop_all; ev "collected"
}

# a halted qube whose firewall.xml cannot be parsed (must not stop the resume)
mk_bad() {
  qvm-check e2e-rv3ca-bad > /dev/null 2>&1 || qvm-create --class AppVM --template e2e-rv3ca-tpl --label gray e2e-rv3ca-bad
  printf '<firewall version="2"><rules><rule>' > /var/lib/qubes/appvms/e2e-rv3ca-bad/firewall.xml
  ls -la /var/lib/qubes/appvms/e2e-rv3ca-bad/firewall.xml; qvm-ls --raw-data --fields NAME,STATE e2e-rv3ca-bad
}
