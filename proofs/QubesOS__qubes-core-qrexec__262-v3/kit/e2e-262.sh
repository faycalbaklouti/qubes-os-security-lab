#!/bin/bash
# QubesOS/qubes-core-qrexec#262 on the bare-metal test machine, in dom0 as root, under the host lock:
#   flock /root/e2e/LOCK bash e2e-262.sh
# Part 1 runs three versions of policy.RegisterArgument through real qrexec calls, each in a scratch
# policy directory, because one bad line in /etc/qubes/policy.d would deny calls for the whole host.
# Part 2 installs the dom0 package built with the change for a real registration, then the official one.
set -u
P=e2e-test
R=/root/e2e/run
B=qube-backend     # qube that registers an argument (the backend)
F=qube-frontend      # qube the argument is registered for (the frontend)
D=/var/tmp/scratch
PF=/etc/qubes/policy.d/30-e2e-test-262.policy
REG=/etc/qubes/policy.d/60-registered-arguments.policy
mkdir -p $R/logs/262
exec > >(tee -a $R/logs/262/run.log) 2>&1
log() { echo "== $(date -u +%FT%TZ) $*"; }
parse() {
    python3 -c 'import sys, pathlib
from qrexec.policy.parser import FilePolicy
FilePolicy(policy_path=[pathlib.Path(sys.argv[1])]); print("policy loads")' "$1" 2>&1 | tail -n 1
}
show() {
    if [ -e "$1" ]; then echo "  file $(stat -c '%A %U:%G' "$1"): $(tr '\n' '|' < "$1")"; else echo "  file: not written"; fi
}

log "dom0 $(uname -r), Xen $(xl info | awk '/xen_version/ {print $3}'), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0
[ -e $REG ] && { log "ABORT: $REG exists already"; exit 1; }
for v in $B $F; do qvm-create -q -t fedora-44-xfce -l red $v && qvm-tags $v add e2e-test >/dev/null; qvm-prefs -q $v memory 400; qvm-prefs -q $v maxmem 800; done
for v in $B $F; do qvm-start -q $v; done
qvm-run -q -u root --pass-io $B "mkdir -p /usr/local/etc/qubes-rpc; printf '#!/bin/sh\necho registered-call-ran-in-\$(hostname)\n' > /usr/local/etc/qubes-rpc/test.Reg; chmod +x /usr/local/etc/qubes-rpc/test.Reg"

log "part 1: three versions of the script, each in a scratch policy directory"
rm -rf $D; mkdir -p $D
rpm2cpio /root/e2e/stock-f41/qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64.rpm | cpio -i --quiet --to-stdout ./etc/qubes-rpc/policy.RegisterArgument > $D/official.py
cp $R/src/main.policy.RegisterArgument $D/main.py
cp $R/src/fix.policy.RegisterArgument $D/fix.py
sha256sum $D/*.py | sed "s|$D/||"
for v in official main fix; do
    mkdir -p $D/$v-policy $D/$v-runtime
    cat > /etc/qubes-rpc/test.Reg-$v <<EOF
#!/usr/bin/python3
# test wrapper: policy.RegisterArgument ($v) with both policy directories in $D
import pathlib, sys, qrexec
qrexec.POLICYPATH = pathlib.Path("$D/$v-policy")
qrexec.RUNTIME_POLICY_PATH = pathlib.Path("$D/$v-runtime")
sys.argv[0] = "$D/$v.py"
exec(compile(open(sys.argv[0]).read(), sys.argv[0], "exec"), {"__name__": "__main__", "__file__": sys.argv[0]})
EOF
    chmod 755 /etc/qubes-rpc/test.Reg-$v
    echo "test.Reg-$v * $B @anyvm allow target=dom0" >> $PF
done
chgrp -R qubes $D; chmod -R g+rwX,o+rX $D; chmod g+s $D/*-policy
echo "policy file $PF:"; sed 's/^/  /' $PF
for v in official main fix; do
    echo "######## $v"
    for case in "test.Reg:a valid service name" "test.Reg+X:a service name with +" ":an empty service name"; do
        arg=${case%%:*}
        rm -f $D/$v-policy/*.policy
        echo "-- $B -> $F, test.Reg-$v+$arg (${case#*:}), argument ARG1"
        qvm-run -q --pass-io $B "printf ARG1 | timeout 30 qrexec-client-vm $F test.Reg-$v+$arg; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
        show $D/$v-policy/60-registered-arguments.policy
        echo "  parse: $(parse $D/$v-policy)"
    done
    echo "-- an existing valid file, then the call with + in the service name"
    printf 'test.Other +KEEP %s %s allow\n' $F $B > $D/$v-policy/60-registered-arguments.policy
    before=$(sha256sum < $D/$v-policy/60-registered-arguments.policy)
    qvm-run -q --pass-io $B "printf ARG2 | timeout 30 qrexec-client-vm $F test.Reg-$v+test.Reg+X; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
    [ "$(sha256sum < $D/$v-policy/60-registered-arguments.policy)" = "$before" ] && echo "  existing file unchanged" || { echo "  existing file changed:"; show $D/$v-policy/60-registered-arguments.policy; }
    echo "  parse: $(parse $D/$v-policy)"
done
echo "policy-register.log, last lines:"; tail -n 14 /var/log/qubes/policy-register.log | sed 's/^/  /'
rm -f /etc/qubes-rpc/test.Reg-official /etc/qubes-rpc/test.Reg-main /etc/qubes-rpc/test.Reg-fix

log "part 2: the dom0 package built with the change, a real registration"
S=/root/e2e/stock-f41
rpm -K $S/qubes-core-qrexec-4*.rpm $S/qubes-core-qrexec-libs-*.rpm $S/qubes-core-qrexec-dom0-*.rpm | sed 's/^/  stock: /'
sha256sum $R/rpms/pr262-dom0/*.rpm | sed 's/^/  test: /'
echo "$(date -u +%FT%TZ) test-run SWAP stock -> qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 4.3.15-1.fc41.pr262 (--noscripts: the policy daemon is not restarted) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
rpm -Uvh --oldpackage --noscripts --notriggers $R/rpms/pr262-dom0/qubes-core-qrexec-4*.rpm $R/rpms/pr262-dom0/qubes-core-qrexec-libs-*.rpm $R/rpms/pr262-dom0/qubes-core-qrexec-dom0-*.rpm 2>&1 | tail -n 3
rpm -q qubes-core-qrexec-dom0; sha256sum /etc/qubes-rpc/policy.RegisterArgument
echo "policy.RegisterArgument +test.Reg $B @anyvm allow target=dom0" > $PF
echo "-- $B -> $F, policy.RegisterArgument+test.Reg, argument ARG1"
qvm-run -q --pass-io $B "printf ARG1 | timeout 30 qrexec-client-vm $F policy.RegisterArgument+test.Reg; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
show $REG
echo "  parse: $(parse /etc/qubes/policy.d)"
echo "-- the registered call, $F -> $B test.Reg+ARG1"
qvm-run -q --pass-io $F "timeout 30 qrexec-client-vm $B test.Reg+ARG1 < /dev/null; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
echo "-- the same argument again"
qvm-run -q --pass-io $B "printf ARG1 | timeout 30 qrexec-client-vm $F policy.RegisterArgument+test.Reg; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
show $REG
tail -n 3 /var/log/qubes/policy-register.log | sed 's/^/  log: /'
rm -f $REG $PF
rpm -Uvh --oldpackage --noscripts --notriggers $S/qubes-core-qrexec-4*.rpm $S/qubes-core-qrexec-libs-*.rpm $S/qubes-core-qrexec-dom0-*.rpm 2>&1 | tail -n 3
rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 && echo "rpm -V clean"
echo "$(date -u +%FT%TZ) test-run SWAP END restored the official 4.3.15-1.fc41 qrexec RPMs, rpm -V $(rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 >/dev/null && echo clean || echo NOT-clean) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

log "cleanup"
for v in $B $F; do qvm-shutdown --wait $v; qvm-remove -f $v >/dev/null; done
rm -rf $D
echo "qubes left: $(qvm-ls --raw-list | grep -c -e "^$B$" -e "^$F$"), policy files left: $(ls $PF $REG 2>/dev/null | wc -l), wrappers left: $(ls /etc/qubes-rpc/ | grep -c test.Reg)"
log "done"
