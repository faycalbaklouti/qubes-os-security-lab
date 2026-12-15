#!/bin/bash
LAB=u49; VM=/srv/e2e/$LAB/vm; LOG=$VM/com1-boot.log; D=$VM/mux
start=$(( $(wc -c < $LOG) + 1 ))
ssh -F $D/ssh_config -o ControlMaster=no -S $D/dom0.cm dom0-master 'nohup sh -c "sleep 2; systemctl reboot" >/dev/null 2>&1 &' </dev/null
echo "reboot requested $(date -u +%T)"
typed=0
for i in $(seq 1 240); do
  new=$(tail -c +$start $LOG)
  if [ $typed = 0 ] && grep -q "Linux version" <<<"$new" && grep -q -E "cryptsetup|Cryptography Setup" <<<"${new#*Linux version}"; then
    sleep 15; /srv/e2e/scripts/qmp.py $LAB type "qubeslab\n"; echo "typed after $((i*5)) s"; typed=1
  fi
  if [ $typed = 1 ]; then
    out=$(timeout 20 python3 /srv/e2e/scripts/dom0-exec.py $LAB 'echo UP; cat /proc/sys/kernel/random/boot_id; uname -r' 15 2>/dev/null)
    if grep -q "^UP" <<<"$out"; then echo "$out"; break; fi
  fi
  sleep 5
done
ssh -F $D/ssh_config -S $D/dom0.cm -O exit dom0-master 2>/dev/null
rm -f $D/dom0.cm
sleep 3
/srv/e2e/$LAB/bin/master-up.sh
