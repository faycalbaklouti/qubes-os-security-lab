#!/bin/bash
# usage: case.sh <label> <bk1|bk2> [qvm-backup-restore options...]
# Runs one qvm-backup-restore from e2e-8481-bkstore, then prints the result.
cd /root/e2e/sec-track-c-8481 || exit 1
label=$1; bk=$2; shift 2
file=$(qvm-run -p --no-gui e2e-8481-bkstore "ls /home/user/$bk/qubes-backup-*")
echo "===== $label  $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM=$(cat /sys/kernel/mm/ksm/run)"
echo "qubes-core-dom0: $(rpm -q qubes-core-dom0)   qubes-core-admin-client: $(rpm -q qubes-core-admin-client)"
echo "management_dispvm: $(qubes-prefs management_dispvm)"
start=$(date +%s)
echo "\$ qvm-backup-restore $* -p pass -d e2e-8481-bkstore $file"
qvm-backup-restore "$@" -p pass -d e2e-8481-bkstore "$file" 2>&1
echo "exit code: $?"
sleep 2
echo "--- qrexec-policy-daemon journal (denied calls from disp-backup-restore)"
journalctl -u qubes-qrexec-policy-daemon --since "@$start" --no-pager -o cat | grep -i 'denied' | grep -v '^$' || echo "(no denied calls)"
echo "--- restored qubes"
for vm in e2e-8481-app e2e-8481-ndisp e2e-8481-keep; do
  if qvm-check -q "$vm" 2>/dev/null; then
    echo "$vm: class=$(qvm-prefs $vm klass) template=$(qvm-prefs $vm template) tags=$(qvm-tags $vm list | tr '\n' ' ')"
    echo "$vm notes: $(qvm-notes --print $vm | sed 's/$/\\n/' | tr -d '\n')"
  else
    echo "$vm: not present"
  fi
done
for vm in e2e-8481-app e2e-8481-keep; do
  if qvm-check -q "$vm" 2>/dev/null; then
    echo "$vm marker: $(qvm-run -p --no-gui $vm "cat /home/user/marker-${vm#e2e-8481-}.txt" 2>&1)"
    qvm-shutdown --wait $vm
  fi
done
echo "===== end $label $(date -u +%FT%TZ)"
