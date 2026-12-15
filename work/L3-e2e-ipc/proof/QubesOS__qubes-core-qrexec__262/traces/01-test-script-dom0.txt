#!/bin/bash
# PR QubesOS/qubes-core-qrexec#262: policy.RegisterArgument token validation and 0664 mode.
# usage: t262.sh sandbox   (stock and PR scripts, real qrexec calls, output redirected to a sandbox dir)
#        t262.sh real      (the installed policy.RegisterArgument; run once with stock, once under the PR RPM)
set -u
L=/root/e2e/L3/log262; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
D=/var/tmp/e2e-l3-reg
echo "== $(date -u +%FT%TZ) mode=$1 $(rpm -q qubes-core-qrexec-dom0) policy.RegisterArgument $(sha256sum /etc/qubes-rpc/policy.RegisterArgument | cut -c1-16)"
qvm-start -q e2e-l3-reg 2>/dev/null; qvm-start -q e2e-l3-b 2>/dev/null
check() { # $1 = policy dir
  for f in $1/60-registered-arguments.policy; do
    [ -e "$f" ] || { echo "  file: not written"; return; }
    echo "  file: $(stat -c '%A %U:%G' $f) content: $(cat -A $f | tr '\n' ' ')"
    echo "  parse as root: $(python3 -c "import sys,pathlib; from qrexec.policy.parser import FilePolicy; FilePolicy(policy_path=pathlib.Path(sys.argv[1])); print('OK')" $1 2>&1 | tail -1)"
    echo "  read as dom0 user: $(sudo -u user python3 -c "import sys,pathlib; from qrexec.policy.parser import FilePolicy; FilePolicy(policy_path=pathlib.Path(sys.argv[1])); print('OK')" $1 2>&1 | tail -1)"
  done
}
if [ "$1" = sandbox ]; then
  for var in stock pr; do
    rm -rf $D/$var; mkdir -p $D/$var/policy; chgrp -R qubes $D; chmod -R 2775 $D
    case $var in stock) rpm=/root/e2e/L3/stock-f41/qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64.rpm;; pr) rpm=$(ls /root/e2e/L3/rpms/qrexec-262-f41/rpms/qubes-core-qrexec-dom0-4*.rpm);; esac
    rpm2cpio $rpm | cpio -i --quiet --to-stdout ./etc/qubes-rpc/policy.RegisterArgument > $D/$var/policy.RegisterArgument
    svc=test.L3Reg$( [ $var = stock ] && echo Stock || echo PR )
    cat > /etc/qubes-rpc/$svc <<EOF
#!/usr/bin/python3
# e2e-l3 test wrapper: runs $var policy.RegisterArgument with POLICYPATH = $D/$var/policy
import pathlib, sys, qrexec
qrexec.POLICYPATH = pathlib.Path("$D/$var/policy")
src = "$D/$var/policy.RegisterArgument"
sys.argv[0] = src
exec(compile(open(src).read(), src, "exec"), {"__name__": "__main__", "__file__": src})
EOF
    chmod 755 /etc/qubes-rpc/$svc
    echo; echo "######## $var script from $(basename $rpm): sha256 $(sha256sum $D/$var/policy.RegisterArgument | cut -c1-16)"
    for c in "e2e-l3-b test.L3Reg" "@default test.L3Reg" "dom0 test.L3Reg" "e2e-l3-b test.L3Reg+X"; do
      set -- $c
      rm -f $D/$var/policy/60-registered-arguments.policy
      echo "-- from e2e-l3-reg: qrexec-client-vm $1 $svc+$2, argument L3ARG"
      qvm-run -q --pass-io e2e-l3-reg "printf L3ARG | timeout 30 qrexec-client-vm $1 $svc+$2; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
      check $D/$var/policy
    done
  done
  rm -f /etc/qubes-rpc/test.L3RegStock /etc/qubes-rpc/test.L3RegPR
  echo "policy-register.log tail:"; tail -n 12 /var/log/qubes/policy-register.log | sed 's/^/  /'
else
  P=/etc/qubes/policy.d/60-registered-arguments.policy
  [ -e $P ] && { echo "unexpected existing $P"; exit 1; }
  qvm-run -q --pass-io e2e-l3-reg "printf L3ARG | timeout 30 qrexec-client-vm e2e-l3-b policy.RegisterArgument+test.L3Reg; echo \"  call exit=\$?\""
  check /etc/qubes/policy.d
  echo "  qrexec-policy-graph as dom0 user: $(sudo -u user qrexec-policy-graph --service test.L3Reg 2>&1 | tail -1 | cut -c1-150)"
  rm -f $P; echo "  removed $P"
fi
qvm-shutdown -q --wait e2e-l3-reg e2e-l3-b
echo "== done $(date -u +%FT%TZ)"
