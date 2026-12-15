# EXP-U27 t4: suspend/resume and clock steps against temporary (expire=) rules. Suspend runs are driven from L0
# (scripts/t4-suspend.sh) because dom0 cannot wake itself.
clocks() { echo "tag=$1 $(date -u +%FT%T.%NZ) $(python3 -c 'import time; print("realtime=%.3f monotonic=%.3f boottime=%.3f" % (time.time(), time.monotonic(), time.clock_gettime(time.CLOCK_BOOTTIME)))') uptime=$(cut -d' ' -f1 /proc/uptime)" >> $D/clocks.txt; }
qdbwatch_start() { local n=$1 ip=$2
  qr $n "mkdir -p /root/u27; setsid nohup bash -c 'prev=; while true; do v=\$(qubesdb-read /qubes-firewall/$ip/0000 2>&1); if [ \"\$v\" != \"\$prev\" ]; then echo \"\$(date +%s.%N) \$(date -u +%FT%T.%NZ) 0000=\$v\" >> /root/u27/qdbwatch-$TEST.log; prev=\$v; fi; sleep 0.5; done' >/dev/null 2>&1 & echo qdbwatch-started"; }
qdbwatch_stop() { local n=$1; qr $n "pkill -f qdbwatch-$TEST; true"; qr $n "cat /root/u27/qdbwatch-$TEST.log" > $D/qdbwatch-$n.log; }
viewwatch_start() { setsid nohup bash -c "while true; do echo \"\$(date +%s.%N) \$(date -u +%FT%TZ) up=\$(cut -d' ' -f1 /proc/uptime) \$(qvm-firewall $C1 list 2>&1 | tail -n +2 | tr -s ' ' | tr '\n' ';')\" >> $D/qvm-firewall-view.log; sleep 5; done" >/dev/null 2>&1 < /dev/null & echo $! > $D/viewwatch.pid; }
t4_prep() { local name=$1 exp=$2
  newtest t4-$name; up_q $FWA $C1 $VPN $VC $SW $WSQ; restrict $C1; clocks prep
  qdbwatch_start $FWA $(qvm-prefs $C1 ip)
  sniff_start; probe_start $C1 1800; probe_start $VC 1800; probe_start $WSQ 1800; sleep 8
  ev "add temporary rule on c1: accept expire=+$exp (what 'Allow full access for N min' does)"
  qvm-firewall $C1 add --before 0 accept expire=+$exp; ev done
  fwlist $C1 with-temp; qdbfw $FWA with-temp; viewwatch_start; echo "PREP_DONE $D"; }
t4_mark() { D=$R/t4-$1; TEST=t4-$1; ev "$2"; clocks "$2"; }
t4_post() { local name=$1 extra=$2
  D=$R/t4-$name; TEST=t4-$name
  ev "dom0 reachable after resume"; clocks post-resume
  fwlist $C1 after-resume; qdbfw $FWA after-resume
  sleep $extra
  ev "end of post-resume observation"; clocks end
  journalctl --since "-60 min" --no-pager -o short-iso-precise 2>/dev/null | grep -i -E 'qubes-suspend|SuspendP|PM: suspend|suspend exit|ACPI: PM|e2e-u27-c1.*firewall' | tail -n 60 > $D/dom0-journal-suspend.txt
  kill $(cat $D/viewwatch.pid) 2>/dev/null
  qdbwatch_stop $FWA; for q in $C1 $VC $WSQ; do probe_stop $q; done; sniff_stop; fwlist $C1 end; qdbfw $FWA end; summ
  restrict $C1; echo "POST_DONE $D"; }
# a compromised clockvm (sys-net) answers qubes.GetDate with a time $1 seconds in the past; dom0 runs qvm-sync-clock
t4_clockback() { local back=$1 exp=$2
  newtest t4-clockback-$back; up_q $FWA $C1 sys-net; restrict $C1; clocks prep
  qdbwatch_start $FWA $(qvm-prefs $C1 ip); sniff_start; probe_start $C1 1200; sleep 8
  ev "add temporary rule on c1: accept expire=+$exp"; qvm-firewall $C1 add --before 0 accept expire=+$exp; ev done
  fwlist $C1 with-temp; viewwatch_start; sleep 20
  qr sys-net "mkdir -p /usr/local/etc/qubes-rpc; printf '#!/bin/sh\ndate -u -d \"-$back seconds\" +%%Y-%%m-%%dT%%H:%%M:%%S,%%N+00:00\n' > /usr/local/etc/qubes-rpc/qubes.GetDate; chmod +x /usr/local/etc/qubes-rpc/qubes.GetDate; cat /usr/local/etc/qubes-rpc/qubes.GetDate" > $D/fake-getdate.txt 2>&1
  ev "dom0 runs qvm-sync-clock; clockvm sys-net answers $back s in the past"; qvm-sync-clock > $D/sync1.txt 2>&1; ev "sync rc=$? dom0 date now $(date -u +%FT%TZ)"; clocks after-step
  sleep $((exp + 20)); ev "original expiry +~20 s passed (monotonic)"; clocks after-orig-expiry
  fwlist $C1 after-orig-expiry; qdbfw $FWA after-orig-expiry; sleep 30
  qr sys-net "rm -f /usr/local/etc/qubes-rpc/qubes.GetDate"
  ev "restore: qvm-sync-clock with the honest clockvm"; qvm-sync-clock > $D/sync2.txt 2>&1; ev "sync rc=$? dom0 date now $(date -u +%FT%TZ)"; clocks restored
  sleep 25; fwlist $C1 after-restore; qdbfw $FWA after-restore
  kill $(cat $D/viewwatch.pid) 2>/dev/null; qdbwatch_stop $FWA; probe_stop $C1; sniff_stop; summ
  restrict $C1; echo "CLOCKBACK_DONE $D"; }

# like t4_post, but runs the workaround (qvm-firewall --reload) WA seconds after resume
t4_post_wa() { local name=$1 extra=$2 wa=$3
  D=$R/t4-$name; TEST=t4-$name
  ev "dom0 reachable after resume"; clocks post-resume
  fwlist $C1 after-resume; qdbfw $FWA after-resume
  sleep $wa
  ev "workaround: qvm-firewall --reload $C1"; qvm-firewall --reload $C1 > $D/workaround.txt 2>&1; ev "workaround done rc=$?"; clocks after-workaround
  qdbfw $FWA after-workaround
  sleep $extra
  ev "end of post-resume observation"; clocks end
  journalctl --since "-60 min" --no-pager -o short-iso-precise 2>/dev/null | grep -i -E 'qubes-suspend|SuspendP|PM: suspend|suspend exit|ACPI: PM' | tail -n 60 > $D/dom0-journal-suspend.txt
  kill $(cat $D/viewwatch.pid) 2>/dev/null
  qdbwatch_stop $FWA; for q in $C1 $VC $WSQ; do probe_stop $q; done; sniff_stop; fwlist $C1 end; qdbfw $FWA end; summ
  restrict $C1; echo "POST_DONE $D"; }

# regression: a temporary rule without any suspend still ends on time
t4_plain_expire() { local exp=$1
  newtest t4-plain-expire-$(rpm -q --qf '%{RELEASE}' qubes-core-dom0 | tr -c 'a-z0-9.\n' '_'); up_q $FWA $C1; restrict $C1; clocks prep
  qdbwatch_start $FWA $(qvm-prefs $C1 ip); sniff_start; probe_start $C1 $((exp + 60)); sleep 8
  ev "add temporary rule on c1: accept expire=+$exp (no suspend)"; qvm-firewall $C1 add --before 0 accept expire=+$exp; ev done
  fwlist $C1 with-temp; sleep $((exp + 40)); ev "end (expiry +40 s)"; fwlist $C1 end; qdbfw $FWA end
  qdbwatch_stop $FWA; probe_stop $C1; sniff_stop; summ; restrict $C1; echo "PLAIN_DONE $D"; }

# t4b: like t4_prep/t4_post but without the Whonix pair (its failed pause spoiled run 2), plus a dom0-clock watcher of
# the net qube's QubesDB entry (qubesdb-read -d) so the rewrite time is on the same clock as dom0's events.
d0watch_start() { local ip=$1
  setsid nohup bash -c "prev=; while true; do v=\$(qubesdb-read -d $FWA /qubes-firewall/$ip/0000 2>&1); if [ \"\$v\" != \"\$prev\" ]; then echo \"\$(date +%s.%N) \$(date -u +%FT%T.%NZ) up=\$(cut -d' ' -f1 /proc/uptime) 0000=\$v\" >> $D/d0watch-fwa-qdb.log; prev=\$v; fi; sleep 0.5; done" >/dev/null 2>&1 < /dev/null & echo $! > $D/d0watch.pid; }
t4b_prep() { local name=$1 exp=$2
  newtest t4-$name; up_q $FWA $C1 $VPN $VC; restrict $C1; clocks prep; rpm -q qubes-core-dom0 > $D/core-dom0-version.txt
  sha256sum /usr/lib/python3.13/site-packages/qubes/api/internal.py >> $D/core-dom0-version.txt
  qdbwatch_start $FWA $(qvm-prefs $C1 ip); d0watch_start $(qvm-prefs $C1 ip)
  sniff_start; probe_start $C1 1800; probe_start $VC 1800; sleep 8
  ev "add temporary rule on c1: accept expire=+$exp (what 'Allow full access for N min' does)"
  qvm-firewall $C1 add --before 0 accept expire=+$exp; ev done
  fwlist $C1 with-temp; qdbfw $FWA with-temp; viewwatch_start; echo "PREP_DONE $D"; }
t4b_post() { local name=$1 extra=$2 wa=${3:-}
  D=$R/t4-$name; TEST=t4-$name
  ev "dom0 reachable after resume"; clocks post-resume
  fwlist $C1 after-resume; qdbfw $FWA after-resume
  if [ -n "$wa" ]; then sleep $wa; ev "workaround: qvm-firewall --reload $C1"; qvm-firewall --reload $C1 > $D/workaround.txt 2>&1; ev "workaround done rc=$?"; clocks after-workaround; qdbfw $FWA after-workaround; fi
  sleep $extra
  ev "end of post-resume observation"; clocks end
  journalctl --since "-40 min" --no-pager -o short-iso-precise 2>/dev/null | grep -i -E 'qubes-suspend|SuspendP|PM: suspend|suspend exit|ACPI: PM|Failed to suspend|timed out' | tail -n 60 > $D/dom0-journal-suspend.txt
  kill $(cat $D/viewwatch.pid) $(cat $D/d0watch.pid) 2>/dev/null
  qdbwatch_stop $FWA; for q in $C1 $VC; do probe_stop $q; done; sniff_stop; fwlist $C1 end; qdbfw $FWA end; summ
  restrict $C1; echo "POST_DONE $D"; }
