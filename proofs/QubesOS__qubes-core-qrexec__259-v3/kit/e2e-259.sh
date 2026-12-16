#!/bin/bash
# QubesOS/qubes-core-qrexec#259 on the bare-metal test machine, in dom0 as root.
# The change goes only into a clone of fedora-44-xfce; dom0 packages stay as they are.
# usage: e2e-259.sh setup | measure | calls | checks | revert | cleanup
set -u
P=e2e-test
R=/root/e2e/run
S=qube-stock    # stock agent
C=qube-change    # agent with the change
X=qube-target    # stock call target
T=template-change    # template with the change
mkdir -p $R/logs/259
exec > >(tee -a $R/logs/259/run.log) 2>&1
log() { echo "== $(date -u +%FT%TZ) $*"; }
inq() { qvm-run -q -u root --pass-io "$@"; }

measure_script='pid=$(systemctl show -p MainPID --value qubes-qrexec-agent)
sw() { awk "/^(non)?voluntary_ctxt_switches/ {s += \$2} END {print s}" /proc/$pid/status; }
echo "agent pid $pid, $(rpm -q qubes-core-qrexec-vm), trigger socket $(stat -c %F /var/run/qubes/qrexec-agent)"
sleep 10
a=$(sw)
for w in 1 2 3; do sleep 60; b=$(sw); echo "idle window $w: $((b - a)) switches in 60 s"; a=$b; done
[ "${1:-}" = idle-only ] && { echo done; exit 0; }
python3 -c "
import socket, time
s = socket.socket(socket.AF_UNIX)
s.connect(\"/var/run/qubes/qrexec-agent\")
s.send(b\"\\0\")
time.sleep(80)
" &
sleep 0.5
a=$(sw); sleep 4; b=$(sw); echo "incomplete trigger request, first 4 s: $((b - a)) switches"
sleep 6
a=$(sw); sleep 60; b=$(sw); echo "60 s after the agent dropped it: $((b - a)) switches"
echo "agent log: $(journalctl -b -u qubes-qrexec-agent --no-pager -o cat | grep -c "Timed out waiting for trigger request") line(s) Timed out waiting for trigger request"
echo done'

tree_service='#!/bin/sh
echo to-the-logger >&2
sleep 1
for pid in $(pgrep -x qrexec-agent) $(pgrep -x logger) $$; do
    printf "%8s %8s %s %s\n" $pid $(awk "/^PPid/ {print \$2}" /proc/$pid/status) $(awk "/^SigBlk/ {print \$2}" /proc/$pid/status) $(cat /proc/$pid/comm)
done'

case $1 in
reinstall)
    log "reinstall: the test build back into $T"
    qvm-shutdown --wait $S $C 2>/dev/null
    qvm-start -q $T
    inq $T 'cd /root/rpms && rpm -Uvh --oldpackage qubes-core-qrexec-4*.rpm qubes-core-qrexec-libs-*.rpm qubes-core-qrexec-vm-4*.rpm qubes-core-qrexec-vm-selinux-*.rpm 2>&1 | tail -n 4; rpm -q qubes-core-qrexec-vm; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm && echo "rpm -V clean"'
    qvm-shutdown --wait $T
    ;;
setup)
    log "setup: dom0 $(uname -r), Xen $(xl info | awk '/xen_version/ {print $3}'), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
    rpm -q qubes-core-qrexec qubes-core-qrexec-dom0
    qvm-clone -q fedora-44-xfce $T && qvm-tags $T add e2e-test >/dev/null
    qvm-start -q $T
    inq $T 'rm -rf /root/rpms; mkdir /root/rpms'
    tar c -C $R/rpms/pr259-vm . | inq $T 'tar x -C /root/rpms'
    inq $T 'cd /root/rpms; sha256sum *.rpm
        rpm -Uvh --oldpackage qubes-core-qrexec-4*.rpm qubes-core-qrexec-libs-*.rpm qubes-core-qrexec-vm-4*.rpm qubes-core-qrexec-vm-selinux-*.rpm 2>&1 | tail -n 4
        rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm qubes-core-qrexec-vm-selinux
        rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm && echo "rpm -V clean"'
    qvm-shutdown --wait $T
    for v in $S:fedora-44-xfce $C:$T $X:fedora-44-xfce; do
        n=${v%%:*} t=${v#*:}
        qvm-create -q -t $t -l red $n && qvm-tags $n add e2e-test >/dev/null
        qvm-prefs -q $n memory 400; qvm-prefs -q $n maxmem 800
    done
    printf 'test.Echo * %s %s allow\ntest.Echo * %s %s allow\n' $S $X $C $X > /etc/qubes/policy.d/30-e2e-test.policy
    for v in $S $C $X; do qvm-start -q $v; done
    for v in $S $C $X; do
        inq $v "mkdir -p /usr/local/etc/qubes-rpc; printf '#!/bin/sh\necho ok\n' > /usr/local/etc/qubes-rpc/test.Echo
            cat > /usr/local/etc/qubes-rpc/test.Tree <<'EOF'
$tree_service
EOF
            chmod +x /usr/local/etc/qubes-rpc/test.Echo /usr/local/etc/qubes-rpc/test.Tree
            cat > /root/qrexec-measure.sh <<'EOF'
$measure_script
EOF
            echo \"$v: \$(rpm -q qubes-core-qrexec-vm), kernel \$(uname -r)\""
    done
    inq $C 'rpm -q qubes-core-qrexec-vm' | grep -q pr259 || { log "ABORT: $C does not run the test build"; exit 1; }
    log "setup done"
    ;;
measure)
    for v in $S $C; do qvm-start -q $v 2>/dev/null; done
    sleep 60
    for v in $S $C; do inq $v "cat > /run/qrexec-measure.sh <<'EOF'
$measure_script
EOF
true"; done
    log "idle and expiry measurement in $S and $C at the same time, no qrexec calls to them while it runs"
    for v in $S $C; do qvm-run -q -u root $v 'systemd-run --quiet --collect --unit=qrexec-measure sh -c "sh /run/qrexec-measure.sh > /run/qrexec-measure.log 2>&1"'; done
    sleep 290
    for v in $S $C; do echo "-- $v"; inq $v 'cat /run/qrexec-measure.log' | sed 's/^/  /'; done
    ;;
calls)
    log "allowed calls to $X, alternating rounds of 25 from each caller, 30 s timeout per call"
    for round in 1 2 3 4 5 6 7 8; do
        for v in $S $C; do
            echo "$v round $round: $(qvm-run -q --pass-io $v "ok=0; hung=0; other=0; for i in \$(seq 25); do out=\$(timeout 30 qrexec-client-vm $X test.Echo < /dev/null 2>&1); rc=\$?; if [ \$rc = 0 ] && [ \"\$out\" = ok ]; then ok=\$((ok + 1)); elif [ \$rc = 124 ]; then hung=\$((hung + 1)); else other=\$((other + 1)); echo \"call \$i rc=\$rc \$out\"; fi; done; echo ok=\$ok hung=\$hung other=\$other" | tr '\n' ' ')"
        done
    done
    for v in $S $C; do echo "$v: denied call: $(qvm-run -q --pass-io $v "qrexec-client-vm $X test.Nope < /dev/null 2>&1; echo exit=\$?" | tr '\n' ' ')"; done
    for v in $S $C; do
        s=$(date +%s.%N); f=0
        for i in $(seq 100); do qvm-run -q --pass-io $v true || f=$((f + 1)); qvm-run -q -u root --pass-io $v true || f=$((f + 1)); done
        e=$(date +%s.%N); echo "$v: 200 qvm-run calls (100 default user, 100 root): failures=$f, $(python3 -c "print(round($e - $s, 1))") s"
    done
    ;;
checks)
    log "signal masks during a root service call (SIGTERM is 0x4000, SIGCHLD 0x10000)"
    for v in $S $C; do echo "-- $v"; qvm-run -q -u root --pass-io --service $v test.Tree 2>&1 | sed 's/^/  /'; echo "  logger output in the journal: $(inq $v 'journalctl -b --no-pager -o cat | grep -c to-the-logger')"; done
    log "SIGTERM: systemctl restart qubes-qrexec-agent three times, timed inside the qube, then a call"
    for v in $S $C; do
        inq $v 'for i in 1 2 3; do s=$(date +%s%N); systemctl restart qubes-qrexec-agent; e=$(date +%s%N); echo "restart $(( (e - s) / 1000000 )) ms, $(systemctl is-active qubes-qrexec-agent)"; done' | sed "s/^/$v: /"
        echo "$v: call after the restarts: $(qvm-run -q --pass-io $v 'echo answered')"
    done
    log "shutdown time"
    for v in $S $C; do s=$(date +%s.%N); qvm-shutdown --wait $v; e=$(date +%s.%N); echo "$v shutdown $(python3 -c "print(round($e - $s, 1))") s"; done
    ;;
revert)
    log "revert: official 4.3.15 packages back into $T, then the idle measurement in $C again"
    qvm-start -q $T
    inq $T 'rm -rf /root/stock; mkdir /root/stock'
    tar c -C $R/rpms/stock-vm . | inq $T 'tar x -C /root/stock'
    inq $T 'cd /root/stock && sha256sum *.rpm && rpm -Uvh --oldpackage *.rpm 2>&1 | tail -n 4; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm qubes-core-qrexec-vm-selinux; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm && echo "rpm -V clean"'
    qvm-shutdown --wait $T $C
    qvm-start -q $C
    echo "$C now: $(inq $C 'rpm -q qubes-core-qrexec-vm')"
    sleep 60
    inq $C "cat > /run/qrexec-measure.sh <<'EOF'
$measure_script
EOF
true"
    qvm-run -q -u root $C 'systemd-run --quiet --collect --unit=qrexec-measure sh -c "sh /run/qrexec-measure.sh idle-only > /run/qrexec-measure.log 2>&1"'
    sleep 200
    echo "-- $C"; inq $C 'cat /run/qrexec-measure.log' | sed 's/^/  /'
    ;;
cleanup)
    log "cleanup"
    for v in $C $S $X $T; do qvm-shutdown --wait $v 2>/dev/null; qvm-remove -f $v >/dev/null 2>&1; done
    rm -f /etc/qubes/policy.d/30-e2e-test.policy
    echo "qubes left: $(qvm-ls --raw-list | grep -cxE "qube-stock|qube-change|qube-target|template-change"), policy file present: $(ls /etc/qubes/policy.d/30-e2e-test.policy 2>/dev/null | wc -l)"
    rpm -q qubes-core-qrexec qubes-core-qrexec-dom0; rpm -V qubes-core-qrexec qubes-core-qrexec-dom0 qubes-core-qrexec-libs && echo "dom0 rpm -V clean"
    ;;
esac
