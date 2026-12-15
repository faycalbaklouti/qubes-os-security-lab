<details><summary>Test script (dom0)</summary>

```sh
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
```

</details>

<details><summary>Before: real policy.RegisterArgument call with the stock 4.3.15 package</summary>

```
== 2026-12-12T10:11:48Z mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 policy.RegisterArgument e56e32671e54ff84
  call exit=0
  file: -rw------- user:user content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
  qrexec-policy-graph as dom0 user: }
  removed /etc/qubes/policy.d/60-registered-arguments.policy
```

</details>

<details><summary>After: real call with the PR package installed in dom0</summary>

```
== 2026-12-12T11:01:45Z mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262.x86_64 policy.RegisterArgument e99f1050acf06474
  call exit=0
  file: -rw-rw-r-- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
  qrexec-policy-graph as dom0 user: }
  removed /etc/qubes/policy.d/60-registered-arguments.policy

# tail of the locked dom0 session (lock1.sh): PR #262 package installed, real call, stock restored
qubes-core-qrexec-dom0-4.3.15-1.fc41  
qubes-core-qrexec-4.3.15-1.fc41       
qubes-core-qrexec-libs-4.3.15-1.fc41  
== 2026-12-12T11:01:45Z mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262.x86_64 policy.RegisterArgument e99f1050acf06474
  call exit=0
  file: -rw-rw-r-- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
  qrexec-policy-graph as dom0 user: }
  removed /etc/qubes/policy.d/60-registered-arguments.policy
== done 2026-12-12T11:02:08Z
qubes-core-qrexec-dom0-4.3.15-1.fc41.l
qubes-core-qrexec-4.3.15-1.fc41.l3pr26
qubes-core-qrexec-libs-4.3.15-1.fc41.l
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-db-4.3.3-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
python3-qubesdb-4.3.3-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
final rpm -V: clean
lock released 11:02:08
```

</details>

<details><summary>Before and after: malformed tokens, stock and PR scripts via real qrexec calls (scratch policy dir)</summary>

```
== 2026-12-12T10:26:07Z mode=sandbox qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 policy.RegisterArgument e56e32671e54ff84

######## stock script from qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64.rpm: sha256 e56e32671e54ff84
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegStock+test.L3Reg, argument L3ARG
    call exit=0
  file: -rw------- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
-- from e2e-l3-reg: qrexec-client-vm @default test.L3RegStock+test.L3Reg, argument L3ARG
    call exit=1
  file: not written
-- from e2e-l3-reg: qrexec-client-vm dom0 test.L3RegStock+test.L3Reg, argument L3ARG
    call exit=0
  file: -rw------- user:qubes content: test.L3Reg +L3ARG dom0 e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegStock+test.L3Reg+X, argument L3ARG
    call exit=0
  file: -rw------- user:qubes content: test.L3Reg+X +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: qrexec.exc.PolicySyntaxError: /var/tmp/e2e-l3-reg/stock/policy/60-registered-arguments.policy:1: service 'test.L3Reg+X' contains invalid characters: ('+',)
  read as dom0 user: qrexec.exc.PolicySyntaxError: /var/tmp/e2e-l3-reg/stock/policy/60-registered-arguments.policy:1: service 'test.L3Reg+X' contains invalid characters: ('+',)

######## pr script from qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262.x86_64.rpm: sha256 e99f1050acf06474
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegPR+test.L3Reg, argument L3ARG
    call exit=0
  file: -rw-rw-r-- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
-- from e2e-l3-reg: qrexec-client-vm @default test.L3RegPR+test.L3Reg, argument L3ARG
    call exit=1
  file: not written
-- from e2e-l3-reg: qrexec-client-vm dom0 test.L3RegPR+test.L3Reg, argument L3ARG
    call exit=1
  file: not written
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegPR+test.L3Reg+X, argument L3ARG
    call exit=1
  file: not written
policy-register.log tail:
  2026-12-12 10:11:49,496 warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  2026-12-12 10:11:49,514 test.L3Reg: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:08,395 test.L3Reg: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:08,960 test.L3Reg: dom0 → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:09,397 test.L3Reg+X: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:09,813 test.L3Reg: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:10,257 test.L3Reg: '' → e2e-l3-reg request refused: invalid frontend domain
  2026-12-12 10:26:10,543 test.L3Reg: 'dom0' → e2e-l3-reg request refused: invalid frontend domain
  2026-12-12 10:26:10,813 'test.L3Reg+X': e2e-l3-b → e2e-l3-reg request refused: invalid service name
== done 2026-12-12T10:26:10Z
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-qrexec#262 head b63afa9a2d76de296d94ea4f9cca67c1c0a33b1f
check-run  success    codecov/patch  https://github.com/QubesOS/qubes-core-qrexec/runs/150328782142
check-run  success    codecov/project  https://github.com/QubesOS/qubes-core-qrexec/runs/150328777176
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    docs/readthedocs.org:qubes-core-qrexec  https://qubes-doc--262.org.readthedocs.build/projects/core-qrexec/en/262/
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-qrexec/-/pipelines/3187759178
```

</details>
