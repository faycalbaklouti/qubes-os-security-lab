#!/bin/bash
# Live run on a Qubes OS 4.3.2 dom0. Throwaway qubes e2e-qifix-be (calls the service, like sys-usb)
# and e2e-qifix-fe (the frontend named in the registration). Own policy file only names them.
set -u
L=/root/e2e/QI-fix; mkdir -p $L
RA=/etc/qubes-rpc/policy.RegisterArgument
REG=/etc/qubes/policy.d/60-registered-arguments.policy
POL=/etc/qubes/policy.d/29-e2e-qifix.policy
echo "== $(cat /etc/qubes-release); $(rpm -q qubes-core-qrexec-dom0); xen $(xl info xen_version)"
test -e $REG && { echo "ABORT: $REG already exists"; exit 1; }
cp -a $RA $L/policy.RegisterArgument.stock
trap 'install -m 0755 -o root -g root $L/policy.RegisterArgument.stock $RA 2>/dev/null; rm -f $REG $POL' EXIT
for q in e2e-qifix-be e2e-qifix-fe; do qvm-check -q $q 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red $q; done
qvm-prefs -s e2e-qifix-be memory 400; qvm-prefs -s e2e-qifix-be qrexec_timeout 400; qvm-prefs -s e2e-qifix-be maxmem 0; qvm-prefs -s e2e-qifix-be netvm ''
qvm-check --running -q e2e-qifix-be || qvm-start -q e2e-qifix-be || { echo 'ABORT: qube did not start'; qvm-remove -q -f e2e-qifix-be e2e-qifix-fe; exit 1; }
exec 8>/root/e2e/LOCK; echo "+ flock /root/e2e/LOCK ($(date -u +%T))"; flock -w 3600 8 || { echo 'ABORT: lock'; exit 1; }
cat > $POL <<'P'
policy.RegisterArgument +e2e.QIfix e2e-qifix-be @anyvm allow target=dom0
P
echo "+ cat $POL"; cat $POL
call() { # $1 = requested target, $2 = argument
  echo "+ [e2e-qifix-be] echo -n $2 | qrexec-client-vm $1 policy.RegisterArgument+e2e.QIfix; echo exit=\$?"
  qvm-run -q --pass-io --no-gui e2e-qifix-be "echo -n $2 | qrexec-client-vm $1 policy.RegisterArgument+e2e.QIfix; echo exit=\$?" 2>&1
  sleep 1
}
show() {
  echo "+ stat -c '%A %U:%G %n' $REG; cat $REG"
  stat -c '%A %U:%G %n' $REG 2>&1 && cat $REG
  echo "+ tail -3 /var/log/qubes/policy-register.log"; tail -3 /var/log/qubes/policy-register.log 2>&1
  echo "+ python3 -c \"from qrexec.policy.parser import FilePolicy; FilePolicy()\""
  python3 -c "from qrexec.policy.parser import FilePolicy; p=FilePolicy(); print('policy parses OK,', sum(1 for r in p.rules if r.service=='e2e.QIfix'), 'e2e.QIfix rule(s)')" 2>&1 | tail -1
}
for ver in stock pr; do
  echo; echo "########## $ver"
  if [ $ver = pr ]; then install -m 0755 -o root -g root $L/policy.RegisterArgument.pr $RA; fi
  echo "+ sha256sum $RA"; sha256sum $RA
  rm -f $REG
  call e2e-qifix-fe KEYHANDLE1
  show
  call dom0 KEYHANDLE2
  echo "+ cat $REG"; cat $REG
done
echo; echo "########## restore"
install -m 0755 -o root -g root $L/policy.RegisterArgument.stock $RA
rm -f $REG $POL
trap - EXIT
flock -u 8; echo "+ lock released ($(date -u +%T))"
qvm-shutdown -q --wait e2e-qifix-be
qvm-remove -q -f e2e-qifix-be e2e-qifix-fe
sha256sum $RA; rpm -V qubes-core-qrexec-dom0 | grep RegisterArgument || echo "rpm -V: policy.RegisterArgument matches the package"
ls $REG $POL 2>&1; qvm-ls --raw-list | grep e2e-qifix || echo "throwaway qubes removed"
