# EXP-U27-ver extra finding-01 run (dom0), sourced by call3.sh after lib.sh:
# a client with a long rule list (its QubesDB update is larger than the 4096-byte vchan ring, so it has to
# queue in dom0 while the firewall qube is paused) plus CPU and timer diagnostics around the suspend.

big_rules() {
  python3 - "$C1" <<'PY'
import sys
import qubesadmin
import qubesadmin.firewall as fw
vm = qubesadmin.Qubes().domains[sys.argv[1]]
rules = [fw.Rule(None, action="accept", dsthost="203.0.113.10/32", proto="udp", dstports="9999")]
rules += [fw.Rule(None, action="accept", dsthost="192.0.2.%d/32" % i, proto="tcp", dstports="443") for i in range(1, 81)]
rules.append(fw.Rule(None, action="drop"))
vm.firewall.save_rules(rules)
print("rules saved:", len(vm.firewall.rules))
PY
}

diag() {
  local out=$R/$RUN/diag-$1.txt
  {
    echo "--- $(date +%s.%3N) $(date -u +%T.%3N) $1"
    echo "dom0 cpus online: $(cat /sys/devices/system/cpu/online); xl info: $(xl info | grep -E '^(nr_cpus|cores_per_socket|threads_per_core|free_memory)' | tr -s ' ' | tr '\n' ';')"
    echo "dom0 clocksource: $(cat /sys/devices/system/clocksource/clocksource0/current_clocksource); load $(cut -d' ' -f1-3 /proc/loadavg)"
    xl vcpu-list | head -n 12
    python3 -c "
import time
t=time.monotonic(); [time.sleep(0.1) for _ in range(20)]; a=time.monotonic()-t
t=time.monotonic(); sum(range(3000000)); b=time.monotonic()-t
print('dom0: 20 x sleep(0.1) took %.2f s; busy loop took %.2f s' % (a, b))"
    for q in $C1 $FW; do
      echo "$q: $(timeout 60 qvm-run -p -u root $q "cat /sys/devices/system/clocksource/clocksource0/current_clocksource; cat /sys/devices/system/cpu/online; cut -d' ' -f1-3 /proc/loadavg; python3 -c \"
import time
t=time.monotonic(); [time.sleep(0.1) for _ in range(20)]; a=time.monotonic()-t
t=time.monotonic(); sum(range(3000000)); b=time.monotonic()-t
print('20 x sleep(0.1) took %.2f s; busy loop took %.2f s' % (a, b))\"" < /dev/null 2>&1 | tr '\n' ' ')"
    done
    xl dmesg | tail -n 6
  } >> $out 2>&1
}

f1_prep_big() {
  RUN=$1; local ta=$2 tb=$3 gap=$4; rm -rf "$R/$RUN"; mkdir -p $R/$RUN
  env_record
  big_rules > $R/$RUN/big-rules.txt 2>&1; snap permanent
  local ip; ip=$(qvm-prefs $C1 ip)
  echo "QubesDB entries for the client: $(qubesdb-multiread -d $FW /qubes-firewall/$ip/ | wc -l) lines, $(qubesdb-multiread -d $FW /qubes-firewall/$ip/ | wc -c) bytes of text (each entry also carries a 72-byte header on the vchan)" >> $R/$RUN/big-rules.txt
  start_capture; start_probe; start_watchers
  ev "baseline: permanent rules only (accept udp 203.0.113.10:9999, 80 more accept rules, then drop)"
  sleep 15
  qvm-firewall $C1 add --before 0 accept dst4=198.51.100.78/32 expire=+$tb
  qvm-firewall $C1 add --before 0 accept expire=+$ta
  snap with-temp
  sed -n '1s/.*expire=\([0-9]*\).*/\1/p' $R/$RUN/qvm-firewall-with-temp.raw > $R/$RUN/endA
  sed -n '2s/.*expire=\([0-9]*\).*/\1/p' $R/$RUN/qvm-firewall-with-temp.raw > $R/$RUN/endB
  echo $(( $(cat $R/$RUN/endA) + gap )) > $R/$RUN/wakeat
  ev "temporary rules added: A = accept (everything) until $(cat $R/$RUN/endA), B = accept 198.51.100.78 until $(cat $R/$RUN/endB); planned wake-up at $(cat $R/$RUN/wakeat)"
  clk "temporary rules added"
  diag before-suspend
  cat $R/$RUN/endA $R/$RUN/endB $R/$RUN/wakeat | tr '\n' ' '; echo
}

f1_post_diag() {
  RUN=$1; local post=$2
  ev "dom0 reachable after resume"
  clk "after resume"
  snap after-resume
  qvm-ls --raw-data --fields NAME,STATE | grep e2e-u27v > $R/$RUN/states-after-resume.txt 2>&1
  diag after-resume
  sleep 100
  diag resume-plus-100
  sleep $(( post - 100 ))
  ev "observation end"
  clk "observation end"
  snap end
  journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep > $R/$RUN/journal-suspend.txt 2>&1
  journalctl -b -o short-precise --no-pager -u qubesd | grep -i "firewall" | tail -n 30 > $R/$RUN/journal-qubesd-firewall.txt 2>&1
  journalctl -b -o short-precise --no-pager -u qubesd | tail -n 40 > $R/$RUN/journal-qubesd-tail.txt 2>&1
  journalctl -b -o short-precise --no-pager -k | grep -E "PM: suspend|ACPI: PM: (Preparing|Waking)|Freezing|Restarting tasks|xen.*suspend|Suspending|Resuming|CPU|clocksource|tsc" | tail -60 > $R/$RUN/journal-kernel-pm.txt 2>&1
  xl dmesg | tail -n 80 > $R/$RUN/xl-dmesg-tail.txt 2>&1
  stop_all
  ev "collected"
}
