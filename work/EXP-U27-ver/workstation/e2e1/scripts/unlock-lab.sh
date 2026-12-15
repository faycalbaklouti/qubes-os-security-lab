#!/bin/bash
# Type the LUKS passphrase after a dom0 reboot of an already-running lab: unlock-lab.sh <lab>
# Start it right after `systemctl reboot` in dom0. Waits for the new dom0 kernel to start
# (a new "Linux version" line in com1-boot.log), then for the initrd's cryptsetup, then types via QMP.
LAB=${1:?lab}; LOG=/srv/e2e/$LAB/vm/com1-boot.log; start=$(( $(wc -c < $LOG) + 1 ))
for i in $(seq 1 180); do
  new=$(tail -c +$start $LOG)
  if grep -q "Linux version" <<<"$new" && grep -q -E "cryptsetup|Cryptography Setup" <<<"${new#*Linux version}"; then
    sleep 15; /srv/e2e/scripts/qmp.py $LAB type "qubeslab\n"; echo "typed after $((i*5)) s"; exit 0
  fi
  sleep 5
done
echo "no cryptsetup prompt seen in 900 s; check with qmp.py $LAB screendump"; exit 1