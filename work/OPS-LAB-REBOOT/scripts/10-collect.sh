#!/bin/bash
# OPS-LAB-REBOOT (resume): copy the first session's reboot evidence into the lane dir; the lab passphrase is redacted.
set -eu
L=/srv/qubes-lab/runs/completion-20261212/OPS-LAB-REBOOT
P=/srv/qubes-lab/runs/ops-lab-reboot-20261212
VM=/srv/qubes-lab/vm
OFF=2955305
cd "$L"
sed -i 's/<lab-luks-passphrase>/<lab-luks-passphrase>/g' 00-predecessor-transcript.txt
sed 's/<lab-luks-passphrase>/<lab-luks-passphrase>/g' $P/reboot-watch.py > 10-reboot-watch.py
cp -p $P/reboot-watch.log 11-reboot-watch.log
tail -c +$((OFF + 1)) $VM/com1-boot.log > 12-com1-boot-from-reboot.log
grep -a -n -E 'reboot: Restarting system|Xen version 4|\] Linux version|Kernel command line|EXT4-fs \(dm-|Startup finished' 12-com1-boot-from-reboot.log | cut -c1-240 > 13-com1-key-lines.txt
python3 scripts/ppm2png.py $P/luks-prompt.ppm 14-screen-luks-prompt.png
python3 scripts/ppm2png.py $P/after-boot.ppm 15-screen-after-boot.png
echo "passphrase occurrences left in lane files:"
grep -c <lab-luks-passphrase> 00-predecessor-transcript.txt 10-reboot-watch.py 11-reboot-watch.log 12-com1-boot-from-reboot.log 13-com1-key-lines.txt || true
ls -l
