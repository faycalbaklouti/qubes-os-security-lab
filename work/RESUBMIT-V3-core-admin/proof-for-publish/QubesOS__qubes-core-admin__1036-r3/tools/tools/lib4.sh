# RESUBMIT-V3-core-admin additions for the last patched suspend run (dom0), sourced by call4.sh after lib.sh:
# CPU-time sampling of every vCPU from dom0, and a "top" sampler inside each qube.

samplers_start() {
  RUN=$1
  for q in $UP $FW $C1; do
    timeout 60 qvm-run -p -u root $q "rm -f $QT/top-$RUN.log; (setsid nohup sh -c 'while true; do echo \"=== \$(date +%s.%N) \$(cat /sys/devices/system/clocksource/clocksource0/current_clocksource)\"; top -b -n 1 -o %CPU -w 140 | sed -n 1,12p; sleep 5; done' > $QT/top-$RUN.log 2>&1 < /dev/null &); echo sampler-started-in-$q" < /dev/null
  done
  rm -f $R/$RUN/vcpu-snap.stop
  systemd-run --collect --unit=rv3ca-snap-$RUN bash $T/vcpu-snap.sh $R/$RUN
  {
    echo "cgroup of each dom0 process of this test, $(date -u +%T):"
    for p in $(pgrep -f 'stamp[.]py|qdbwatch[.]py|fwlistwatch[.]sh|tick[.]py|qvm-run -p|qrexec-client'); do echo "  $p $(cut -d: -f3 /proc/$p/cgroup) $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-90)"; done
  } > $R/$RUN/cgroups.txt 2>&1
}

samplers_collect() {
  RUN=$1
  touch $R/$RUN/vcpu-snap.stop
  for q in $UP $FW $C1; do
    timeout 150 qvm-run -p -u root $q "cat $QT/top-$RUN.log; pkill -f 'while true; do echo'" < /dev/null > $R/$RUN/top-$q.log 2>/dev/null
  done
  wc -l $R/$RUN/top-*.log $R/$RUN/vcpu-snap.log 2>/dev/null | tail -n 5
}

f1_post_final() {
  RUN=$1; local post=$2
  ev "dom0 reachable after resume"
  clk "after resume"
  snap after-resume
  qvm-ls --raw-data --fields NAME,STATE | grep e2e-rv3ca > $R/$RUN/states-after-resume.txt 2>&1
  sleep $post
  ev "observation end"
  clk "observation end"
  snap end
  journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep > $R/$RUN/journal-suspend.txt 2>&1
  journalctl -b -o short-precise --no-pager -u qubesd | grep -i "firewall" | tail -n 30 > $R/$RUN/journal-qubesd-firewall.txt 2>&1
  journalctl -b -o short-precise --no-pager -k | grep -E "PM: suspend|ACPI: PM: (Preparing|Waking)|Freezing|Restarting tasks|xen.*suspend|Suspending|Resuming" | tail -40 > $R/$RUN/journal-kernel-pm.txt 2>&1
  samplers_collect $RUN
  stop_all
  ev "collected"
}
