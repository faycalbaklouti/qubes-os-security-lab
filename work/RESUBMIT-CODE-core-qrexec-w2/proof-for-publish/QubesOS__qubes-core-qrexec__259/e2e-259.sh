#!/bin/bash
# End-to-end run for the 15 Dec revision of QubesOS/qubes-core-qrexec#259 on bare-metal Qubes OS 4.3.2:
# the revision's qube packages go only into a clone of fedora-44-xfce; dom0 packages are not changed.
set -u
D=/root/e2e/rcqw2; LOG=$D/logs; mkdir -p $LOG
LANE=RESUBMIT-CODE-core-qrexec-w2
BOOT=$(cat /proc/sys/kernel/random/boot_id)
P=e2e-rcqw2
exec > >(tee -a $LOG/run-259.log) 2>&1
note() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
inq() { local out rc; out=$(timeout "${3:-120}" qvm-run -q -u "${4:-user}" --pass-io "$1" "$2" 2>&1); rc=$?; printf '%s\n' "$out" | sed 's/^/  /'; echo "  [qvm-run in $1 exit $rc]"; }
svc() { printf '%s\n' "$3" | qvm-run -q -u root --pass-io "$1" "mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/$2 && chmod +x /usr/local/etc/qubes-rpc/$2"; }
cleanup() {
  for v in $P-s $P-p $P-x $P-t259; do qvm-check -q "$v" 2>/dev/null && { qvm-kill "$v" > /dev/null 2>&1; qvm-remove -f "$v"; }; done
  rm -f /etc/qubes/policy.d/30-$P.policy
  echo "== cleanup: qubes left: $(qvm-ls --raw-list | grep -c "^$P-"); 30-$P.policy present: $(ls /etc/qubes/policy.d/30-$P.policy 2>/dev/null | wc -l)"
  note "NOTE END: $P-s, $P-p, $P-x and $P-t259 removed, 30-$P.policy removed; no dom0 package change"
}

echo "== $(date -u +%FT%TZ) $(hostname) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $BOOT KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-qrexec-dom0
note "NOTE START: throwaway qubes $P-s, $P-p, $P-x (AppVMs of fedora-44-xfce and of its clone $P-t259 with the qubes-core-qrexec#259 revision's qube packages) and /etc/qubes/policy.d/30-$P.policy for an idle-wakeup test; no dom0 package change"
cat > /etc/qubes/policy.d/30-$P.policy <<'EOF'
rcqw2.Echo * @tag:e2e-rcqw2 @tag:e2e-rcqw2 allow
rcqw2.Denied * @tag:e2e-rcqw2 @anyvm deny notify=no
EOF
for v in $P-s $P-p $P-x $P-t259; do qvm-check -q "$v" 2>/dev/null && qvm-remove -f "$v"; done
qvm-clone -q fedora-44-xfce $P-t259 && qvm-start -q $P-t259
for r in $D/rpms/259vm/*.rpm; do qvm-run -q -u root --pass-io $P-t259 "cat > /tmp/$(basename "$r")" < "$r"; done
inq $P-t259 'rpm -Uvh /tmp/qubes-core-qrexec*.rpm 2>&1 | tail -n 2; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm qubes-core-qrexec-vm-selinux; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm && echo "rpm -V clean"' 300 root
qvm-shutdown -q --wait $P-t259
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= $P-s
qvm-create -q -C AppVM -t $P-t259 -l red --prop netvm= $P-p
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= $P-x
for v in $P-s $P-p $P-x; do qvm-tags $v add e2e-rcqw2; qvm-start -q $v; done
for v in $P-s $P-p; do
  echo "-- $v"; inq $v 'rpm -q qubes-core-qrexec-vm; uname -r; pgrep -a qrexec-fork-se | head -n 1' 60 root
  svc $v rcqw2.Sigmask '#!/bin/sh
for pid in $(pgrep -P $PPID); do echo "$(cat /proc/$pid/comm) $(grep SigBlk /proc/$pid/status)"; done
echo "data-handling $(grep SigBlk /proc/$PPID/status)"
echo to-the-logger >&2'
done
svc $P-x rcqw2.Echo '#!/bin/sh
echo "${#QREXEC_SERVICE_ARGUMENT}"'
sleep 20

echo; echo "== idle: main-thread context switches of qrexec-agent per 60 s, sampled inside each qube by a detached sampler (no qrexec calls during the windows)"
cat > $D/sampler.sh <<'EOS'
p=$(systemctl show -P MainPID qubes-qrexec-agent)
sleep 5
for i in 0 1 2 3; do
  echo "$(date +%s) $(awk '/ctxt_switches/{s+=$2} END{print s}' /proc/$p/task/$p/status)"
  [ $i -lt 3 ] && sleep 60
done > /run/rcqw2-idle.log
EOS
for v in $P-s $P-p; do qvm-run -q -u root --pass-io $v 'cat > /run/rcqw2-idle.sh && systemd-run -q --unit=rcqw2-idle sh /run/rcqw2-idle.sh' < $D/sampler.sh; done
sleep 200
for v in $P-s $P-p; do echo "-- $v"; qvm-run -q -u root --pass-io $v 'cat /run/rcqw2-idle.log' | awk 'NR>1{print "  window " NR-1 ": " $2-prev " switches in " $1-pt " s"} {prev=$2; pt=$1}'; done

echo; echo "== a trigger request left incomplete (1 byte of the 8-byte header) until the agent drops it after 5 s, then 60 s idle"
cat > $D/trigger.sh <<'EOS'
p=$(systemctl show -P MainPID qubes-qrexec-agent)
c() { awk '/ctxt_switches/{s+=$2} END{print s}' /proc/$p/task/$p/status; }
sleep 5; a=$(c)
python3 -c 'import socket, time; s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec-agent"); s.send(b"\x13"); time.sleep(15)' &
sleep 4; b=$(c)
wait; sleep 2; f=$(c); sleep 60; g=$(c)
echo "first 4 s with the request pending: $((b-a)) switches; 60 s after it was dropped: $((g-f)) switches; agent log: $(journalctl -q -u qubes-qrexec-agent --since '-3min' | grep -c 'Timed out waiting for trigger request') 'Timed out waiting for trigger request' line(s)" > /run/rcqw2-trigger.log
EOS
for v in $P-s $P-p; do qvm-run -q -u root --pass-io $v 'cat > /run/rcqw2-trigger.sh && systemd-run -q --unit=rcqw2-trigger sh /run/rcqw2-trigger.sh' < $D/trigger.sh; done
sleep 100
for v in $P-s $P-p; do echo "-- $v: $(qvm-run -q -u root --pass-io $v 'cat /run/rcqw2-trigger.log')"; done

echo; echo "== a root service call (handled by a forked data handling process, which also starts a logger for the service's stderr): blocked signals; SIGTERM is bit 0x4000"
for v in $P-s $P-p; do echo "-- $v"; timeout 60 qrexec-client -d $v "root:QUBESRPC rcqw2.Sigmask dom0" < /dev/null 2>&1 | sed 's/^/  /'; done

echo; echo "== calls between qubes, a denied call, default-user calls through the fork server, 200 qvm-run calls"
for v in $P-s $P-p; do
  echo "-- $v"
  inq $v "ok=0; for i in \$(seq 20); do [ \"\$(timeout 20 qrexec-client-vm $P-x rcqw2.Echo+x)\" = 1 ] && ok=\$((ok+1)); done; echo \"20 allowed calls to $P-x, \$ok returned the service output\"; timeout 20 qrexec-client-vm $P-x rcqw2.Denied; echo \"denied call exit=\$?\""
  inq $v 'echo "default-user call: user=$(id -un) parent=$(tr "\0" " " < /proc/$PPID/cmdline | cut -c1-60)"'
  s=$(date +%s.%N); fail=0
  for i in $(seq 100); do qvm-run -q --pass-io $v true > /dev/null 2>&1 || fail=$((fail+1)); qvm-run -q -u root --pass-io $v true > /dev/null 2>&1 || fail=$((fail+1)); done
  e=$(date +%s.%N); echo "  200 qvm-run calls (100 default user, 100 root): failures=$fail, $(awk -v a=$s -v b=$e 'BEGIN{printf "%.1f", b-a}') s"
done

echo; echo "== SIGTERM: systemctl restart qubes-qrexec-agent three times (timed inside the qube), then a call"
for v in $P-s $P-p; do
  for i in 1 2 3; do
    qvm-run -q -u root --pass-io $v 's=$(date +%s%N); systemctl restart qubes-qrexec-agent; e=$(date +%s%N); echo "restart $(( (e-s)/1000000 )) ms, active=$(systemctl is-active qubes-qrexec-agent)"' | sed "s/^/  $v: /"
    sleep 2
  done
  inq $v 'echo "agent answers after the restarts"'
done

echo; echo "== shutdown time"
for v in $P-s $P-p; do s=$(date +%s.%N); qvm-shutdown -q --wait $v; e=$(date +%s.%N); echo "  $v shutdown $(awk -v a=$s -v b=$e 'BEGIN{printf "%.1f", b-a}') s"; done

echo; echo "== cleanup $(date -u +%FT%TZ)"
cleanup
echo "== done $(date -u +%FT%TZ)"
