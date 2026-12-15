#!/bin/bash
# #544 qvm-start-daemon in an audio-only AudioVM (sys-audio setup from qvm.sys-audio): stock python3-qubesadmin 4.3.36 vs 4.3.36 + PR
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-saud e2e-l2-hvm"
SA=e2e-l2-saud; HV=e2e-l2-hvm; POL=/etc/qubes/policy.d/29-e2e-l2.policy
hdr "qubes-core-admin-client#544 head 9b36a8a3d863 (backported onto release4.3 = v4.3.36 as 28a45aca)"
echo "-- AudioVM policy (copied from qvm/sys-audio.sls, name replaced) -> $POL"
sed -n '/contents: |/,/^$/p' /srv/formulas/base/virtual-machines-formula/qvm/sys-audio.sls | grep "admin\." | sed "s/^ *//; s/sys-audio/$SA/g" > $POL
cat $POL | sed 's/^/   /'
qvm-prefs $SA virt_mode; qvm-service $SA; echo "$HV: virt_mode=$(qvm-prefs $HV virt_mode) audiovm=$(qvm-prefs $HV audiovm) guivm=$(qvm-prefs $HV guivm) tags=$(qvm-tags $HV | tr '\n' ' ')"
qvm-start -q $SA 2>/dev/null; sleep 3
run_case(){ # $1 tag
  qvm-run -p -u user --no-gui $SA "rpm -q python3-qubesadmin; ls /var/run/qubes-service/; pkill -f qvm-start-daemon; sleep 1; nohup qvm-start-daemon --watch --all -v > /tmp/daemon-$1.log 2>&1 & sleep 5; pgrep -af qvm-start-daemon | cut -c1-100"
  T=$(date '+%Y-%m-%d %H:%M:%S')
  echo "   $(date +%T) qvm-start $HV (HVM with stubdomain)"; qvm-start $HV; sleep 25
  echo "   in $SA: pacat for $HV: $(qvm-run -p --no-gui $SA 'pgrep -af pacat-simple-vchan | cut -c1-80')"; echo "   in $SA: qubes-guid processes: $(qvm-run -p --no-gui $SA 'pgrep -c qubes-guid')"
  qvm-shutdown --wait $HV; sleep 3
  echo "   dom0 qrexec policy log for calls from $SA since $T:"
  journalctl --since "$T" --no-pager -o short-iso | grep -E "$SA" | grep -E "denied|refused|deny|CheckWithTemplate" | sed -E 's/^\S+ //' | sort | uniq -c | sed 's/^/     /' | head -12
  echo "   denied CheckWithTemplate+gui count: $(journalctl --since "$T" --no-pager | grep "$SA" | grep -c 'CheckWithTemplate+gui.*denied\|denied.*CheckWithTemplate+gui')"
  echo "   notifications shown by dom0 for denied calls: $(journalctl --since "$T" --no-pager | grep -c 'Denied: admin.vm.feature.CheckWithTemplate')"
  echo "   daemon log in $SA:"; qvm-run -p --no-gui $SA "cat /tmp/daemon-$1.log" | sed 's/^/     /' | tail -12
}
echo; echo "######## stock python3-qubesadmin in $SA"; run_case stock
echo; echo "######## PR build installed in $SA (non-persistent AppVM root)"
tar -C $B/rpms/cacvm544 -cf - . | qvm-run -p -u root --no-gui $SA 'mkdir -p /root/p && cd /root/p && tar -xf - && rpm -Uvh --oldpackage python3-qubesadmin-*.rpm qubes-core-admin-client-*.rpm 2>&1 | tail -2; rpm -q python3-qubesadmin qubes-core-admin-client'
run_case pr544
rm -f $POL; echo "policy file removed: $(ls $POL 2>&1)"
qvm-shutdown --wait $SA; echo "$SA shut down (its root changes are discarded)"
