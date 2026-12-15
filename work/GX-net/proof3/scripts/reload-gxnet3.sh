#!/bin/bash
# Module reload / vif detach-attach regression on both kernels.
L=/root/e2e/GX-net
F=e2e-gx-nf
B=e2e-gx-nb
for V in stock patched; do
	OUT=$L/logs/reload-$V
	mkdir -p $OUT
	bash $L/boot-variant.sh $V > $OUT/boot.log 2>&1
	NBIP=$(qvm-prefs $B ip)
	{
	echo "[$(date -u +%T)] variant=$V dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
	qvm-run -q -p -u root --no-gui $F 'uname -r; cat /proc/sys/kernel/random/boot_id'
	echo "--- frontend: rmmod/modprobe xen_netfront, then ping"
	timeout 90 qvm-run -q -p -u root --no-gui $F "rmmod xen_netfront && sleep 2 && modprobe xen_netfront && sleep 6; ip -br a show eth0; ping -c 3 -W 3 $NBIP; dmesg | grep -iE 'netfront|vif|BUG:|WARNING:' | tail -8"
	echo "--- frontend: vif detach (unbind) and re-attach (bind), then ping"
	timeout 90 qvm-run -q -p -u root --no-gui $F "echo vif-0 > /sys/bus/xen/drivers/vif/unbind; sleep 3; echo vif-0 > /sys/bus/xen/drivers/vif/bind; sleep 6; ip -br a show eth0; ping -c 3 -W 3 $NBIP"
	echo "--- backend: dmesg"
	timeout 60 qvm-run -q -p -u root --no-gui $B "dmesg | grep -iE 'vif|BUG:|WARNING:' | tail -10"
	echo "--- console BUG/WARNING count"
	tail -c 200000 /var/log/xen/console/guest-$F.log | grep -cE 'BUG:|WARNING:|Oops' 
	tail -c 200000 /var/log/xen/console/guest-$B.log | grep -cE 'BUG:|WARNING:|Oops'
	} > $OUT/transcript.txt 2>&1
done
echo RELOAD DONE
