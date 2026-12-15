#!/bin/bash
# EXP-U34 regression run of qubes-core-qrexec#262 on the R4.4 development lab, adapted from the L3 t262.sh:
# lane qube names, a lane policy file, and only the installed policy.RegisterArgument (main af10573 here).
# usage: t262-r44.sh sandbox   (installed script via a wrapper service, output redirected to a sandbox dir)
#        t262-r44.sh real      (the installed policy.RegisterArgument, real policy directory)
#        t262-r44.sh cleanup   (remove the lane policy file and qubes)
set -u
K=/root/completion-20261212/EXP-U34; L=$K/log262; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
D=/var/tmp/e2e-u34-reg
POL=/etc/qubes/policy.d/28-e2e-u34-262.policy
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) mode=$1 $(rpm -q qubes-core-qrexec-dom0) policy.RegisterArgument $(sha256sum /etc/qubes-rpc/policy.RegisterArgument | cut -c1-16) (main af10573: 519600ee73a225de)"
if [ "$1" = cleanup ]; then
  rm -f $POL /etc/qubes-rpc/test.U34RegStock /etc/qubes/policy.d/60-registered-arguments.policy; rm -rf $D
  for q in e2e-u34-reg e2e-u34-b; do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; done
  echo "cleaned up"; exit 0
fi
for q in e2e-u34-reg e2e-u34-b; do
  qvm-check -q $q 2>/dev/null || qvm-create -q -t fedora-44-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=400 $q
done
cat > $POL <<'EOF'
policy.RegisterArgument +test.U34Reg e2e-u34-reg @anyvm allow target=dom0
test.U34RegStock * e2e-u34-reg dom0 allow
test.U34RegStock * e2e-u34-reg @default allow target=dom0
test.U34RegStock * e2e-u34-reg @anyvm allow target=dom0
EOF
echo "lane policy $POL:"; sed 's/^/  /' $POL
qvm-start -q e2e-u34-reg 2>/dev/null; qvm-start -q e2e-u34-b 2>/dev/null
check() { # $1 = policy dir
  for f in $1/60-registered-arguments.policy; do
    [ -e "$f" ] || { echo "  file: not written"; return; }
    echo "  file: $(stat -c '%A %U:%G' $f) content: $(cat -A $f | tr '\n' ' ')"
    echo "  parse as root: $(python3 -c "import sys,pathlib; from qrexec.policy.parser import FilePolicy; FilePolicy(policy_path=pathlib.Path(sys.argv[1])); print('OK')" $1 2>&1 | tail -1)"
    echo "  read as dom0 user: $(sudo -u user python3 -c "import sys,pathlib; from qrexec.policy.parser import FilePolicy; FilePolicy(policy_path=pathlib.Path(sys.argv[1])); print('OK')" $1 2>&1 | tail -1)"
  done
}
if [ "$1" = sandbox ]; then
  var=stock
  rm -rf $D/$var; mkdir -p $D/$var/policy; chgrp -R qubes $D; chmod -R 2775 $D
  cp /etc/qubes-rpc/policy.RegisterArgument $D/$var/policy.RegisterArgument
  svc=test.U34RegStock
  cat > /etc/qubes-rpc/$svc <<EOF
#!/usr/bin/python3
# e2e-u34 test wrapper: runs the installed policy.RegisterArgument with POLICYPATH = $D/$var/policy
import pathlib, sys, qrexec
qrexec.POLICYPATH = pathlib.Path("$D/$var/policy")
src = "$D/$var/policy.RegisterArgument"
sys.argv[0] = src
exec(compile(open(src).read(), src, "exec"), {"__name__": "__main__", "__file__": src})
EOF
  chmod 755 /etc/qubes-rpc/$svc
  echo; echo "######## installed script (copy of /etc/qubes-rpc/policy.RegisterArgument): sha256 $(sha256sum $D/$var/policy.RegisterArgument | cut -c1-16)"
  for c in "e2e-u34-b test.U34Reg" "@default test.U34Reg" "dom0 test.U34Reg" "e2e-u34-b test.U34Reg+X"; do
    set -- $c
    rm -f $D/$var/policy/60-registered-arguments.policy
    echo "-- from e2e-u34-reg: qrexec-client-vm $1 $svc+$2, argument L3ARG"
    qvm-run -q --pass-io e2e-u34-reg "printf L3ARG | timeout 30 qrexec-client-vm $1 $svc+$2; echo \"  call exit=\$?\"" 2>&1 | sed 's/^/  /'
    check $D/$var/policy
  done
  rm -f /etc/qubes-rpc/test.U34RegStock
  echo "policy-register.log tail:"; tail -n 8 /var/log/qubes/policy-register.log 2>/dev/null | sed 's/^/  /'
else
  P=/etc/qubes/policy.d/60-registered-arguments.policy
  [ -e $P ] && { echo "unexpected existing $P"; exit 1; }
  qvm-run -q --pass-io e2e-u34-reg "printf L3ARG | timeout 30 qrexec-client-vm e2e-u34-b policy.RegisterArgument+test.U34Reg; echo \"  call exit=\$?\""
  check /etc/qubes/policy.d
  echo "  qrexec-policy-graph as dom0 user: $(sudo -u user qrexec-policy-graph --service test.U34Reg 2>&1 | tail -1 | cut -c1-150)"
  rm -f $P; echo "  removed $P"
fi
qvm-shutdown -q --wait e2e-u34-reg e2e-u34-b
echo "== done $(date -u +%FT%TZ)"
