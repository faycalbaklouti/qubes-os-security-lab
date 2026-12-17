#!/bin/bash
set -u
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id) host: $(hostname) $(systemctl --version | head -1)"
d=$(mktemp -d /srv/lanes/LHF-SWEEP-SH-RUST-20261217-ver/tmp/looptest.XXXX)
f="$d/disk"$'\t'"tabname.img"
truncate -s 8M "$f"
printf 'label: dos\n,,L\n' | sfdisk -q "$f"
dev=$(losetup -fP --show "$f")
udevadm settle
echo "loop device: $dev"
echo "--- raw properties containing TAB (cat -A shows ^I) ---"
udevadm info -q all -x -p "/sys/class/block/${dev#/dev/}" | grep ^E: | cat -A | grep -E 'LOOP|\^I' || true
echo "--- partition properties with TAB ---"
udevadm info -q all -x -p "/sys/class/block/${dev#/dev/}p1" | grep ^E: | cat -A | grep -E '\^I' || echo "(none)"
echo "--- refresh_another expansion of the parent (word count only) ---"
launch_env=$(udevadm info -q all -x -p "/sys/class/block/${dev#/dev/}" | grep ^E: | cut -d ' ' -f 2- | tr ' ' ':')
n=0; bad=0
for w in $launch_env; do n=$((n+1)); case "$w" in *=*) ;; *) bad=$((bad+1)); echo "word without '=': $w";; esac; done
echo "words: $n  words-without-equals: $bad"
losetup -d "$dev"
rm -f "$f"; rmdir "$d"
echo "cleaned up: $(losetup -a | grep -c tabname || true) loop devices left"
