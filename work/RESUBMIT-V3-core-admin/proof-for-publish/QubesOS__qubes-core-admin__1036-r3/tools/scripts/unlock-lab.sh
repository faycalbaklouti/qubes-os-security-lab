#!/bin/bash
# Type the LUKS passphrase after a dom0 reboot of an already-running lab: unlock-lab.sh <lab>
# Start it right after `systemctl reboot` in dom0. Waits for the new dom0 kernel to start
# (a new "Linux version" line in com1-boot.log), then for the initrd's cryptsetup, then types via QMP.
# A passphrase typed before the prompt is drawn is lost, so it types again every 45 s (up to 6 times)
# until the initrd switches to the real root ("Switch Root" on com1).
LAB=${1:?lab}; LOG=/srv/e2e/$LAB/vm/com1-boot.log; start=$(( $(wc -c < $LOG) + 1 ))
for i in $(seq 1 180); do
  new=$(tail -c +$start $LOG)
  if grep -q "Linux version" <<<"$new" && grep -q -E "cryptsetup|Cryptography Setup" <<<"${new#*Linux version}"; then
    for try in 1 2 3 4 5 6; do
      sleep 15; /srv/e2e/scripts/qmp.py $LAB type "qubeslab\n"; echo "typed (try $try) after $((i*5)) s"
      for j in 1 2 3 4 5 6; do
        sleep 5
        tail -c +$start $LOG | grep -a -q "Switch Root" && { echo "switched to the real root"; exit 0; }
      done
    done
    echo "no switch to the real root after 6 tries; check with qmp.py $LAB screendump"; exit 1
  fi
  sleep 5
done
echo "no cryptsetup prompt seen in 900 s; check with qmp.py $LAB screendump"; exit 1
