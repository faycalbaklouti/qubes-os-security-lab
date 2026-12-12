#!/bin/bash
# GX-net live tests. Run as root in dom0 of the bare-metal Qubes OS 4.3.2 test host.
# Usage: gx-net.sh regression|netfront|netback|netbackbig stock|patched [run-label]
set -uo pipefail
B=e2e-gx-nb
F=e2e-gx-nf
BASE=/root/e2e/GX-net
CON=/var/log/xen/console
CASE=$1
VARIANT=$2
LABEL=${3:-$VARIANT}
OUT=$BASE/logs/$CASE-$LABEL
NBIP=$(qvm-prefs $B ip)
NFIP=$(qvm-prefs $F ip)
mkdir -p "$OUT"

say() { echo "[$(date -u +%T)] $*"; }
runb() { timeout 90 qvm-run -q -u root -p --no-gui $B "$1"; }
runf() { timeout 90 qvm-run -q -u root -p --no-gui $F "$1"; }
vifname() { echo "vif$(xl domid $F).0"; }

start_case() {
	exec > >(tee -a "$OUT/transcript.txt") 2>&1
	say "case=$CASE variant=$VARIANT label=$LABEL"
	OFF_B=$(stat -c %s "$CON/guest-$B.log" 2>/dev/null || echo 0)
	OFF_F=$(stat -c %s "$CON/guest-$F.log" 2>/dev/null || echo 0)
	uname -a
	echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
	xl info | grep -E 'xen_version|xen_caps'
	qvm-ls --raw-data --fields NAME,STATE,IP,NETVM,KERNEL,VCPUS,MEMORY | grep e2e-gx-n
	for q in $B $F; do
		echo "$q kernel=$(qvm-prefs $q kernel) kernelopts=$(qvm-prefs $q kernelopts)"
		timeout 90 qvm-run -q -u root -p --no-gui $q 'uname -a; echo "qube_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; cat /proc/cmdline; zcat /proc/config.gz | grep -E "CONFIG_(KASAN|KPROBES|XEN_NETDEV_(FRONTEND|BACKEND))="'
		if [ -f "$BASE/KVER.$VARIANT" ]; then
			EXPECTED=$(cat "$BASE/KVER.$VARIANT")
			timeout 30 qvm-run -q -u root -p --no-gui $q "uname -r | grep -Fx '$EXPECTED'" || return 1
		fi
	done
}

end_case() {
	sleep 2
	for q in $B $F; do
		if [ "$q" = "$B" ]; then OFF=$OFF_B; else OFF=$OFF_F; fi
		tail -c +$((OFF + 1)) "$CON/guest-$q.log" > "$OUT/console-$q.log"
		if timeout 30 qvm-run -q -u root -p --no-gui $q dmesg > "$OUT/dmesg-$q.txt" 2>&1; then
			say "$q responsive; dmesg captured"
		else
			say "$q did not answer qrexec"
		fi
		xl list $q > "$OUT/xl-list-$q.txt" 2>&1
		grep -E 'KASAN|BUG:|WARNING:|Oops|Kernel panic|OOB hit|Impossible number|nf_ctrl_fault|nb_rx_racer|nf_rx_probe' \
			"$OUT/console-$q.log" | tail -30 || true
	done
}

case_regression() {
	say "ordinary ping and multi-slot ping"
	runf "ping -c 5 -W 3 $NBIP" || return 1
	runf "ping -c 20 -i 0.05 -s 8000 -W 3 $NBIP" || return 1
	say "100 MiB HTTP transfer"
	runb "mkdir -p /home/user/gx-www; if [ ! -f /home/user/gx-www/data.bin ]; then dd if=/dev/urandom of=/home/user/gx-www/data.bin bs=1M count=100 status=none; fi; sha256sum /home/user/gx-www/data.bin; nft add rule ip qubes custom-input ip saddr $NFIP tcp dport 18080 accept; systemctl stop gx-http 2>/dev/null || true; systemctl reset-failed gx-http 2>/dev/null || true; systemd-run --unit=gx-http --description=GX-test-HTTP /usr/bin/busybox httpd -f -p 0.0.0.0:18080 -h /home/user/gx-www; sleep 1; systemctl is-active gx-http"
	runf "rm -f /home/user/data.bin; curl --fail --silent --show-error --max-time 240 --output /home/user/data.bin http://$NBIP:18080/data.bin; stat -c 'bytes=%s' /home/user/data.bin; sha256sum /home/user/data.bin"
	SHA_B=$(runb 'sha256sum /home/user/gx-www/data.bin' | awk '{print $1}')
	SHA_F=$(runf 'sha256sum /home/user/data.bin' | awk '{print $1}')
	echo "http_sha256_backend=$SHA_B"
	echo "http_sha256_frontend=$SHA_F"
	test "$SHA_B" = "$SHA_F" || { say "HTTP CHECKSUM MISMATCH"; return 1; }

	say "qvm-firewall remains installed in the netvm"
	qvm-firewall $F list
	runb 'nft list table ip qubes-firewall' > "$OUT/nft-qubes-firewall.txt"
	runb 'nft list table ip qubes' > "$OUT/nft-qubes.txt"
	grep -E "qbs-|ip saddr $NFIP|accept|reject" "$OUT/nft-qubes-firewall.txt" | tail -25 || true
	grep -E "18080|$NFIP" "$OUT/nft-qubes.txt" | tail -15 || true
	runb "nft list chain ip qubes-firewall qbs-$(echo $NFIP | tr . -) | grep -q accept" || {
		say "frontend qvm-firewall chain is missing its configured accept rule"
		return 1
	}

	say "restart both qubes, then repeat ping and HTTP checksum"
	qvm-shutdown --wait --timeout 90 $F
	qvm-shutdown --wait --timeout 90 $B
	qvm-start $B
	qvm-start $F
	sleep 5
	runf 'uname -r; echo "qube_boot_id=$(cat /proc/sys/kernel/random/boot_id)"' || return 1
	runf "ping -c 3 -W 3 $NBIP" || return 1
	if [ -f "$BASE/KVER.$VARIANT" ]; then
		EXPECTED=$(cat "$BASE/KVER.$VARIANT")
		runf "uname -r | grep -Fx '$EXPECTED'" || return 1
		runb "uname -r | grep -Fx '$EXPECTED'" || return 1
	fi
	runb "nft add rule ip qubes custom-input ip saddr $NFIP tcp dport 18080 accept; systemd-run --unit=gx-http --description=GX-test-HTTP /usr/bin/busybox httpd -f -p 0.0.0.0:18080 -h /home/user/gx-www; sleep 1; systemctl is-active gx-http; sha256sum /home/user/gx-www/data.bin"
	runf "rm -f /home/user/data.bin; curl --fail --silent --show-error --max-time 240 --output /home/user/data.bin http://$NBIP:18080/data.bin; stat -c 'bytes_after_restart=%s' /home/user/data.bin; sha256sum /home/user/data.bin"
	SHA_F=$(runf 'sha256sum /home/user/data.bin' | awk '{print $1}')
	test "$SHA_B" = "$SHA_F" || { say "POST-RESTART HTTP CHECKSUM MISMATCH"; return 1; }
	qvm-firewall $F list
	say "regression passed"
}

case_netfront() {
	VIF=$(vifname)
	say "load backend RX rewriter on $VIF and passive frontend kprobe"
	runf 'set -e; mount -t debugfs none /sys/kernel/debug 2>/dev/null || true; insmod /root/nf_rx_probe.ko ifname=eth0' || return 1
	runb "set -e; mount -t debugfs none /sys/kernel/debug 2>/dev/null || true; insmod /root/nb_rx_racer.ko ifname=$VIF bad_offset=4000 bad_status=3000 delay_step_ns=250 max_delay_ns=30000" || return 1
	runb "nft add rule ip qubes custom-input ip saddr $NFIP tcp dport 18080 accept; systemctl reset-failed gx-http 2>/dev/null || true; systemd-run --unit=gx-http --description=GX-test-HTTP /usr/bin/busybox httpd -f -p 0.0.0.0:18080 -h /home/user/gx-www; sleep 1; systemctl is-active gx-http" || return 1
	for round in 1 2 3 4 5; do
		say "netfront iteration $round: 240 large pings plus a 100 MiB TCP transfer"
		runf "ping -q -c 240 -i 0.005 -s 6000 -W 5 $NBIP" || true
		runf "curl --fail --silent --show-error --max-time 90 --output /dev/null http://$NBIP:18080/data.bin" || true
		runb 'cat /sys/kernel/debug/nb_rx_racer' || return 1
		runf 'cat /sys/kernel/debug/nf_rx_probe' || return 1
	done
	NBSTATS=$(runb 'cat /sys/kernel/debug/nb_rx_racer') || return 1
	NFSTATS=$(runf 'cat /sys/kernel/debug/nf_rx_probe') || return 1
	echo "final_backend_stats: $NBSTATS"
	echo "final_frontend_stats: $NFSTATS"
	runb 'echo 0 > /sys/module/nb_rx_racer/parameters/active; rmmod nb_rx_racer'
	runf 'rmmod nf_rx_probe'
	runb 'dmesg | grep -E "nb_rx_racer|xen-netback" | tail -15'
	runf 'dmesg | grep -E "nf_rx_probe|KASAN|BUG:|Oops" | tail -25'
	echo "$NBSTATS" | grep -Eq 'raced_slots=[1-9][0-9]*' || { say "no continuation slots were rewritten"; return 1; }
	echo "$NFSTATS" | grep -Eq 'multi_frag_skbs=[1-9][0-9]*' || { say "frontend probe saw no multi-frag SKBs"; return 1; }
	if [ "$VARIANT" = stock ]; then
		echo "$NFSTATS" | grep -Eq 'oob_hits=[1-9][0-9]*' || { say "stock positive control failed: no OOB fragment accepted"; return 1; }
	else
		echo "$NFSTATS" | grep -q 'oob_hits=0 ' || { say "patched kernel accepted an OOB fragment or probe failed"; return 1; }
	fi
	say "netfront assertions passed"
}

case_netback() {
	FID=$(xl domid $F)
	BP=backend/vif/$FID/0
	say "install the test-only control ring and reconnect the vif"
	runf 'set -e; mount -t debugfs none /sys/kernel/debug 2>/dev/null || true; insmod /root/nf_ctrl_fault.ko ifname=eth0; cat /sys/kernel/debug/nf_ctrl_fault/stats; echo vif-0 > /sys/bus/xen/drivers/vif/unbind' || return 1
	sleep 4
	runf 'xenstore-read device/vif/0/state; ls -l /sys/bus/xen/devices/vif-0/driver 2>&1 || true'
	runb "xenstore-read $BP/state" || return 1
	runf 'echo vif-0 > /sys/bus/xen/drivers/vif/bind' || return 1
	sleep 7
	runf 'xenstore-read device/vif/0/state; xenstore-ls device/vif/0; ip -br address show eth0'
	runb "xenstore-read $BP/state; dmesg | grep -E 'ctrl|vif$FID' | tail -15"
	runf "ping -c 3 -W 3 $NBIP" || return 1

	say "one valid SET_HASH_ALGORITHM(TOEPLITZ) control request"
	NORMAL=$(runf 'echo normal > /sys/kernel/debug/nf_ctrl_fault/command; sleep 2; cat /sys/kernel/debug/nf_ctrl_fault/stats') || return 1
	echo "$NORMAL"
	echo "$NORMAL" | grep -Eq 'normal_responses=[1-9][0-9]*' || { say "netback did not answer the valid control request"; return 1; }
	echo "$NORMAL" | grep -q 'status=0,' || { say "valid control request returned an error"; return 1; }
	runb 'ps -eLo pid,comm,args | grep -E "xen-netback|ctrl|irq/.*vif" | grep -v grep || true'

	say "inject req_prod = req_cons + 100000000 and send one event"
	runf 'echo fault 100000000 > /sys/kernel/debug/nf_ctrl_fault/command; cat /sys/kernel/debug/nf_ctrl_fault/stats' || return 1
	for delay in 1 2 3 5 10; do
		sleep $delay
		say "sample after cumulative delay step ${delay}s"
		runf 'cat /sys/kernel/debug/nf_ctrl_fault/stats'
		runb 'ps -eLo pid,comm,time,pcpu,args | grep -E "xen-netback|ctrl|irq/.*vif" | grep -v grep || true'
	done
	if [ "$VARIANT" = stock ]; then
		for extra in 1 2 3 4 5 6; do
			STATS=$(runf 'cat /sys/kernel/debug/nf_ctrl_fault/stats')
			echo "$STATS"
			echo "$STATS" | grep -q 'shared_rsp_prod=100000001 ' && break
			sleep 5
		done
	fi
	FINAL=$(runf 'cat /sys/kernel/debug/nf_ctrl_fault/stats') || return 1
	echo "final_control_stats: $FINAL"
	runf "ping -c 3 -W 3 $NBIP" || return 1
	NBDMESG=$(runb 'dmesg | grep -E "Impossible number|xen-netback|ctrl" | tail -20') || return 1
	echo "$NBDMESG"
	if [ "$VARIANT" = stock ]; then
		echo "$FINAL" | grep -q 'shared_rsp_prod=100000001 ' || { say "stock backend did not finish the injected request range"; return 1; }
	else
		echo "$FINAL" | grep -q 'shared_rsp_prod=1 ' || { say "patched backend processed bogus control requests"; return 1; }
		echo "$NBDMESG" | grep -q 'Impossible number of control requests' || { say "patched rejection was not logged"; return 1; }
	fi
	say "netback assertions passed"
}

case_netbackbig() {
	FID=$(xl domid $F)
	BP=backend/vif/$FID/0
	DELTA=4294000000
	say "install the test-only control ring and reconnect the vif"
	runf 'set -e; mount -t debugfs none /sys/kernel/debug 2>/dev/null || true; insmod /root/nf_ctrl_fault.ko ifname=eth0; echo vif-0 > /sys/bus/xen/drivers/vif/unbind' || return 1
	sleep 4
	runf 'echo vif-0 > /sys/bus/xen/drivers/vif/bind' || return 1
	sleep 7
	runb "xenstore-read $BP/state" || return 1
	runf "ping -c 3 -W 3 $NBIP" || return 1
	NORMAL=$(runf 'echo normal > /sys/kernel/debug/nf_ctrl_fault/command; sleep 2; cat /sys/kernel/debug/nf_ctrl_fault/stats') || return 1
	echo "$NORMAL"
	echo "$NORMAL" | grep -q 'status=0,' || { say "valid control request failed"; return 1; }
	TPID=$(runb "pgrep -f 'irq/.*xen-netback-ctrl' | head -1")
	echo "ctrl_irq_thread_pid=$TPID"
	runb "chrt -p $TPID; taskset -p $TPID; nproc"
	cpu_ticks() { runb "awk '{print \$14+\$15}' /proc/$TPID/stat"; }
	say "baseline: 20 pings from the frontend through the backend"
	runf "ping -q -c 20 -i 0.2 -W 2 $NBIP | tail -2"
	T0=$(cpu_ticks); echo "ctrl_thread_cpu_ticks_before=$T0 (USER_HZ=$(runb 'getconf CLK_TCK'))"
	say "inject req_prod = req_cons + $DELTA with one event; pings run during the backend's loop"
	runf "systemd-run --unit=gx-ping --description=GX-ping /usr/bin/ping -D -i 0.2 -W 2 -c 600 -w 130 $NBIP > /dev/null; echo fault $DELTA > /sys/kernel/debug/nf_ctrl_fault/command" || return 1
	START=$(date +%s)
	DONE=
	for i in $(seq 1 26); do
		sleep 5
		S=$(runf 'cat /sys/kernel/debug/nf_ctrl_fault/stats')
		RP=$(echo "$S" | grep -o 'shared_rsp_prod=[0-9]*')
		LOAD=$(runb 'cat /proc/loadavg')
		echo "t=$(( $(date +%s) - START ))s $RP ctrl_thread_cpu_ticks=$(cpu_ticks) netvm_loadavg=$LOAD"
		echo "$S" | grep -q "shared_rsp_prod=$((1 + DELTA)) " && { DONE=$(( $(date +%s) - START )); break; }
		[ "$VARIANT" = patched ] && [ $i -ge 3 ] && break
	done
	T1=$(cpu_ticks)
	echo "ctrl_thread_cpu_ticks_after=$T1 delta_ticks=$((T1 - T0)) completed_after_s=${DONE:-not-completed}"
	runf 'sleep 2; journalctl -u gx-ping --no-pager -o cat | tail -4; systemctl stop gx-ping 2>/dev/null; true'
	runf 'journalctl -u gx-ping --no-pager -o cat | grep -c "time=" ; journalctl -u gx-ping --no-pager -o cat | grep -o "time=[0-9.]*" | sort -t= -k2 -n | tail -3'
	runf "ping -c 3 -W 3 $NBIP" || return 1
	runb 'dmesg | grep -E "Impossible number|ctrl" | tail -5'
	if [ "$VARIANT" = stock ]; then
		test -n "$DONE" || say "stock loop did not finish within the window"
	else
		echo "$S" | grep -q 'shared_rsp_prod=1 ' || { say "patched backend processed bogus control requests"; return 1; }
	fi
	say "netbackbig done"
}

start_case || exit 1
case_$CASE
RC=$?
end_case
exit $RC
