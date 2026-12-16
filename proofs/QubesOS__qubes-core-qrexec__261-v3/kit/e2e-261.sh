#!/bin/bash
# QubesOS/qubes-core-qrexec#261 on the bare-metal test machine, in dom0 as root:
#   flock /root/e2e/LOCK bash e2e-261.sh
# A qube's agent comes from its template and its qrexec-daemon is the dom0 binary that was installed
# when the qube started; each daemon keeps that binary for the life of the qube. So the dom0 package
# built with the change is installed only while three of the qubes start, then the official one again.
set -u
P=e2e-test
R=/root/e2e/run
T=template-change        # template with the change
SS1=qube-official-a       # stock agent, stock daemon (caller)
SS2=qube-official-b       # stock agent, stock daemon (target)
PP1=qube-change-a       # new agent, new daemon (caller)
PP2=qube-change-b       # new agent, new daemon (target)
SP=qube-old-agent         # stock agent, new daemon
PS=qube-old-daemon         # new agent, stock daemon
ALL="$SS1 $SS2 $PP1 $PP2 $SP $PS"
PF=/etc/qubes/policy.d/30-e2e-test-261.policy
S=/root/e2e/stock-f41
mkdir -p $R/logs/261
exec > >(tee -a $R/logs/261/run.log) 2>&1
log() { echo "== $(date -u +%FT%TZ) $*"; }
inq() { qvm-run -q -u root --pass-io "$@"; }
dpid() { pgrep -o -f "^/usr/sbin/qrexec-daemon .* $1 user$"; }
alive() { p=$(dpid $1); [ -n "$p" ] && echo "daemon up (pid $p)" || echo "daemon GONE"; }
agent() { timeout 20 qvm-run -q -u root --pass-io $1 'systemctl is-active qubes-qrexec-agent' 2>&1 | tail -n 1; }

log "dom0 $(uname -r), Xen $(xl info | awk '/xen_version/ {print $3}'), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0
echo "official daemon $(sha256sum /usr/sbin/qrexec-daemon | cut -c1-16), test build $(rpm2cpio $R/rpms/pr261-dom0/qubes-core-qrexec-dom0-4*.rpm | cpio -i --quiet --to-stdout ./usr/sbin/qrexec-daemon | sha256sum | cut -c1-16)"

log "template with the change"
qvm-clone -q fedora-44-xfce $T && qvm-tags $T add e2e-test >/dev/null
qvm-start -q $T
inq $T 'rm -rf /root/rpms; mkdir /root/rpms'
tar c -C $R/rpms/pr261-vm . | inq $T 'tar x -C /root/rpms'
inq $T 'cd /root/rpms; sha256sum *.rpm; rpm -Uvh --oldpackage qubes-core-qrexec-4*.rpm qubes-core-qrexec-libs-*.rpm qubes-core-qrexec-vm-4*.rpm qubes-core-qrexec-vm-selinux-*.rpm 2>&1 | tail -n 4; rpm -q qubes-core-qrexec-vm; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm && echo "rpm -V clean"'
qvm-shutdown --wait $T
for v in $SS1:fedora-44-xfce $SS2:fedora-44-xfce $SP:fedora-44-xfce $PP1:$T $PP2:$T $PS:$T; do
    n=${v%%:*}; qvm-create -q -t ${v#*:} -l red $n && qvm-tags $n add e2e-test >/dev/null && qvm-tags $n add e2e-test-261 >/dev/null
    qvm-prefs -q $n memory 400; qvm-prefs -q $n maxmem 800
done
echo "test.Count * @tag:e2e-test-261 @tag:e2e-test-261 allow" > $PF

log "start the stock-daemon qubes with the official dom0 package"
for v in $SS1 $SS2 $PS; do qvm-start -q $v; done
log "start the new-daemon qubes with the dom0 package built with the change"
echo "$(date -u +%FT%TZ) test-run SWAP stock -> qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 4.3.15-1.fc41.pr261 while 3 throwaway qubes start (--noscripts) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
rpm -Uvh --oldpackage --noscripts --notriggers $R/rpms/pr261-dom0/qubes-core-qrexec-4*.rpm $R/rpms/pr261-dom0/qubes-core-qrexec-libs-*.rpm $R/rpms/pr261-dom0/qubes-core-qrexec-dom0-*.rpm 2>&1 | tail -n 3
rpm -q qubes-core-qrexec-dom0
for v in $PP1 $PP2 $SP; do qvm-start -q $v; echo "qvm-start $v exit=$?"; done
rpm -Uvh --oldpackage --noscripts --notriggers $S/qubes-core-qrexec-4*.rpm $S/qubes-core-qrexec-libs-*.rpm $S/qubes-core-qrexec-dom0-*.rpm 2>&1 | tail -n 3
rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 && echo "rpm -V clean"
echo "$(date -u +%FT%TZ) test-run SWAP END restored the official 4.3.15-1.fc41 qrexec RPMs, rpm -V $(rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 >/dev/null && echo clean || echo NOT-clean) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

log "what each qube runs"
for v in $ALL; do
    p=$(dpid $v)
    inq $v "mkdir -p /usr/local/etc/qubes-rpc; printf '#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT} from=\$QREXEC_REMOTE_DOMAIN\nwc -c\n' > /usr/local/etc/qubes-rpc/test.Count; chmod +x /usr/local/etc/qubes-rpc/test.Count"
    echo "$v: agent $(inq $v 'rpm -q qubes-core-qrexec-vm'), daemon pid $p exe $(sha256sum /proc/$p/exe | cut -c1-16)"
done

calls() {
    for c in $ALL; do for t in $ALL; do [ $c = $t ] && continue
        echo "$c -> $t: $(qvm-run -q --pass-io $c "echo hi | timeout 30 qrexec-client-vm $t test.Count+short 2>&1 | tr '\n' ' '; echo exit=\$?" 2>&1 | tr '\n' ' ')"
    done; done
    for v in $ALL; do echo "dom0 -> $v: user $(timeout 30 qvm-run -q --pass-io $v 'echo ok' 2>&1 | tail -n 1), root $(timeout 30 qvm-run -q -u root --pass-io $v 'echo ok' 2>&1 | tail -n 1), refused $(qvm-run -q --pass-io $v "qrexec-client-vm $PP2 test.Nope < /dev/null 2>&1; echo exit=\$?" | tr '\n' ' ')"; done
    for v in $ALL; do timeout 30 qrexec-client -e -d $v "root:touch /tmp/qrexec-justexec-$1"; sleep 1; echo "qrexec-client -e $v: $(inq $v "ls /tmp/qrexec-justexec-$1 2>&1")"; done
}
log "normal calls before the long ones"
calls before

ARG=$(head -c 4500 /dev/zero | tr '\0' a)
long_call() {
    out=$(qvm-run -q --pass-io $1 "echo payload | timeout 60 qrexec-client-vm $2 test.Count+$ARG; echo exit=\$?" 2>&1 | tr '\n' ' ')
    echo "$1 -> $2 (4,500-byte argument): $(echo "$out" | cut -c1-200)"
    echo "  caller $1: $(alive $1); target $2: $(alive $2), agent $(agent $2)"
    echo "  caller daemon log: $(tail -n 2 /var/log/qubes/qrexec.$1.log | tr '\n' ' ' | cut -c1-300)"
    echo "  target daemon log: $(tail -n 2 /var/log/qubes/qrexec.$2.log | tr '\n' ' ' | cut -c1-300)"
}
log "qube -> qube calls with a 4,500-byte argument"
long_call $PP1 $PP2
long_call $SS1 $SS2
long_call $PS $PP2

CMD="echo $(head -c 5000 /dev/zero | tr '\0' b) | wc -c"
log "dom0 -> qube command lines of ${#CMD} bytes with qrexec-client (MSG_EXEC_CMDLINE)"
for v in $PP2 $SS2; do
    for u in user DEFAULT; do
        out=$(timeout 60 qrexec-client -d $v "$u:$CMD" 2>&1 | tail -n 2 | tr '\n' ' '); rc=$?
        echo "$v $u: output '$out'; $(alive $v), agent $(agent $v)"
        echo "  daemon log: $(tail -n 2 /var/log/qubes/qrexec.$v.log | tr '\n' ' ' | cut -c1-300)"
    done
done

log "mixed versions: a new daemon forwards a long call to a qube whose agent is the official one"
long_call $PP1 $SP

log "normal calls after the long ones"
calls after

log "cleanup"
for v in $ALL $T; do qvm-shutdown --wait $v 2>/dev/null; qvm-remove -f $v >/dev/null 2>&1; done
rm -f $PF
echo "qubes left: $(qvm-ls --raw-list | grep -c -e "^qube-official-" -e "^qube-change-" -e "^qube-old-agent$" -e "^qube-old-daemon$" -e "^$T$"), policy file left: $(ls $PF 2>/dev/null | wc -l)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 && echo "dom0 rpm -V clean"
log "done"
