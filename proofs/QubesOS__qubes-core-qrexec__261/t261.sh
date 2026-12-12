#!/bin/bash
# PR QubesOS/qubes-core-qrexec#261: control-vchan payloads over 4 KiB.
# Qubes (started beforehand by swap-start.sh):
#   x261s: stock agent, stock dom0 qrexec-daemon      x261p/y261p: PR agent, PR daemon
#   x261m: stock agent, PR daemon (mixed)              e2e-l3-b: stock agent, stock daemon (target)
set -u
L=/root/e2e/L3/log261; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
for v in e2e-l3-b e2e-l3-x261s; do qvm-start -q $v 2>/dev/null; done
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p e2e-l3-b; do
  p=$(pgrep -f "qrexec-daemon .* $v " | head -1)
  echo "$v: agent $(qvm-run -q -u root --pass-io $v 'rpm -q qubes-core-qrexec-vm') daemon pid $p exe $(sha256sum /proc/$p/exe | cut -c1-16)"
  qvm-run -q -u root --pass-io $v 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT} from=\$QREXEC_REMOTE_DOMAIN; wc -c\n" > /usr/local/etc/qubes-rpc/test.L3Count; chmod +x /usr/local/etc/qubes-rpc/test.L3Count; sync'
done
echo "reference: stock 4.3.15 qrexec-daemon $(sha256sum /usr/sbin/qrexec-daemon | cut -c1-16) (installed now), PR build $(rpm2cpio /root/e2e/L3/rpms/qrexec-261-f41/rpms/qubes-core-qrexec-dom0-4*.rpm | cpio -i --quiet --to-stdout ./usr/sbin/qrexec-daemon | sha256sum | cut -c1-16)"
alive() { p=$(pgrep -f "qrexec-daemon .* $1 " | head -1); [ -n "$p" ] && echo "daemon alive (pid $p)" || echo "daemon GONE"; }
echo; echo "== regression first: normal calls"
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p; do
  echo "$v: dom0->qube $(timeout 30 qvm-run -q --pass-io $v 'echo ok') | qube->b $(qvm-run -q --pass-io $v 'echo hi | timeout 30 qrexec-client-vm e2e-l3-b test.L3Count+short | tr "\n" " "')"
done
ARG=$(head -c 4500 /dev/zero | tr '\0' a)
CMD="echo $(head -c 5000 /dev/zero | tr '\0' b) | wc -c"
echo; echo "== A: dom0 -> qube command line of ${#CMD} bytes (qvm-run, MSG_EXEC_CMDLINE)"
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m; do
  out=$(timeout 60 qvm-run -q --pass-io $v "$CMD" 2>&1); rc=$?
  echo "$v: exit=$rc output='$(echo $out | cut -c1-120)'; $(alive $v); follow-up qvm-run: $(timeout 30 qvm-run -q --pass-io $v 'echo ok' 2>&1 | tail -1)"
  echo "  daemon log: $(tail -n 2 /var/log/qubes/qrexec.$v.log | tr '\n' ' ' | cut -c1-300)"
done
echo; echo "== B: qube -> qube call with a ${#ARG}-byte service argument (MSG_TRIGGER_SERVICE3 + MSG_EXEC_CMDLINE)"
for pair in "e2e-l3-x261p e2e-l3-y261p" "e2e-l3-x261s e2e-l3-b"; do
  set -- $pair
  out=$(qvm-run -q --pass-io $1 "echo payload | timeout 60 qrexec-client-vm $2 test.L3Count+$ARG; echo exit=\$?" 2>&1)
  echo "$1 -> $2: $(echo $out | cut -c1-200)"
  echo "  caller $(alive $1); target $(alive $2)"
  echo "  caller daemon log: $(tail -n 2 /var/log/qubes/qrexec.$1.log | tr '\n' ' ' | cut -c1-300)"
done
echo; echo "== after: normal calls"
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p; do
  echo "$v: $(timeout 30 qvm-run -q --pass-io $v 'echo dom0-call-ok' 2>&1 | tail -1)"
done
qvm-shutdown -q --wait e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p e2e-l3-b
echo "== done $(date -u +%FT%TZ)"
