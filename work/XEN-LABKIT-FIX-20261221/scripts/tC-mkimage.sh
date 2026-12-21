#!/bin/bash
# tC-mkimage.sh - mkimage.sh's provision, reboot and finalize steps (B6, B5, N2), with kitfix-1 as the builder VM.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase C"
P=$(cat "$F/run/kitfix-1/port")
BT=$F/test/buildtest
rm -rf "$BT"
mkdir -p "$BT/build/xen44" "$BT/images"
ln -s "$K/keys" "$BT/keys"
for v in new orig; do
	src=$F/build/mkimage.sh
	[ "$v" = new ] || src=$F/ORIG/build/mkimage.sh
	sed -e "s|^K=/srv/qubes-lab/xenlab\$|K=$BT|" -e "s|PORT=22391 ;;|PORT=$P ;;|" "$src" > "$BT/mkimage-$v.sh"
	run diff "$src" "$BT/mkimage-$v.sh"
done
M=$BT/mkimage-new.sh
MO=$BT/mkimage-orig.sh

echo "### A fresh boot record for kitfix-1 (its record from phase B is older than the reset there)"
run_timed "$NEW" reboot kitfix-1
"$NEW" dmesg kitfix-1 > /dev/null 2> "$LOG/C-dmesg-before.err" < /dev/null
echo "[new dmesg before the mkimage reboot: exit $?; stderr: '$(cat "$LOG/C-dmesg-before.err")']"
echo

echo "### The builder VM gets the new provision.sh and the GRUB generator, as the push step copies them"
run "$NEW" ssh kitfix-1 'cat > /root/provision.sh' < "$F/build/provision.sh"
run "$NEW" ssh kitfix-1 'cat > /root/08_xenlab' < "$F/build/08_xenlab"
run "$NEW" ssh kitfix-1 'ls /var/lib/xenlab-build; sha256sum /root/provision.sh /root/08_xenlab' < /dev/null

echo "### B6 before: the original provision step returns while provision.sh still builds XTF"
run "$NEW" ssh kitfix-1 'rm /var/lib/xenlab-build/xtf && make -C /opt/xtf clean > /dev/null' < /dev/null
run_timed bash "$MO" xen44 provision xtf
run "$NEW" ssh kitfix-1 'pgrep -fa "^bash /root/provision.sh"' < /dev/null
echo "### B6 after: the new provision step started now waits for that run and starts no second one"
run_timed bash "$M" xen44 provision xtf
run "$NEW" ssh kitfix-1 'pgrep -fc "^bash /root/provision.sh"; grep -c "xtf: start" /root/provision.log; tail -n 2 /root/provision.log' < /dev/null

echo "### B6 after: one step from the start, timed"
run "$NEW" ssh kitfix-1 'rm /var/lib/xenlab-build/xtf && make -C /opt/xtf clean > /dev/null' < /dev/null
run_timed bash "$M" xen44 provision xtf
echo "### B6 after: a failing step fails the provision step"
run "$NEW" ssh kitfix-1 'rm /var/lib/xenlab-build/xtf && cp /opt/xtf/Makefile /root/xtf-Makefile.bak && echo "this-line-breaks-make" >> /opt/xtf/Makefile' < /dev/null
run_timed bash "$M" xen44 provision xtf
run "$NEW" ssh kitfix-1 'tail -n 2 /root/provision.log; cp /root/xtf-Makefile.bak /opt/xtf/Makefile' < /dev/null
run_timed bash "$M" xen44 provision xtf

echo "### N2: the system step again, with the two added timers"
run "$NEW" ssh kitfix-1 'rm /var/lib/xenlab-build/system' < /dev/null
run_timed bash "$M" xen44 provision system
run "$NEW" ssh kitfix-1 'systemctl is-enabled apt-daily.timer apt-daily-upgrade.timer man-db.timer e2scrub_all.timer fstrim.timer apt-listchanges.timer dpkg-db-backup.timer' < /dev/null

echo "### B6 after: the reboot step returns once a new boot answers"
run "$NEW" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id' < /dev/null
run_timed bash "$M" xen44 reboot
run "$NEW" ssh kitfix-1 'cat /proc/sys/kernel/random/boot_id; xl dmesg | grep -m1 "Xen version"' < /dev/null
echo "### B4: the new dmesg notices this reboot, which xenlab didn't make"
"$NEW" dmesg kitfix-1 > "$LOG/C-dmesg-after-mkimage-reboot.txt" 2> "$LOG/C-dmesg-after-mkimage-reboot.err" < /dev/null
echo "[new dmesg: exit $?; stderr: $(cat "$LOG/C-dmesg-after-mkimage-reboot.err")]"
echo

echo "### B6 after: finalize refuses while a step marker is missing, before it cleans anything"
run "$NEW" ssh kitfix-1 'mv /var/lib/xenlab-build/system /root/system.marker' < /dev/null
run bash "$M" xen44 finalize
run "$NEW" ssh kitfix-1 'ls /root/provision.log && mv /root/system.marker /var/lib/xenlab-build/system' < /dev/null

echo "### B6 and B5 after: the whole finalize step, with kitfix-1 as the builder VM and a 64 MB stand-in for work.qcow2"
qemu-img create -q -f qcow2 "$BT/build/xen44/work.qcow2" 64M
cp "$F/run/kitfix-1/qemu.pid" "$BT/build/xen44/qemu.pid"
printf '%0128d  xen43.qcow2\n%0128d  xen44.qcow2\n' 0 1 > "$BT/images/XENLAB.SHA512SUMS"
run cat "$BT/images/XENLAB.SHA512SUMS"
run_timed bash "$M" xen44 finalize
run ls -la "$BT/images" "$BT/build/xen44"
run cat "$BT/images/XENLAB.SHA512SUMS"
run bash -c "cd $BT/images && sha512sum -c --ignore-missing XENLAB.SHA512SUMS"
run "$NEW" list
stamp "phase C done"
