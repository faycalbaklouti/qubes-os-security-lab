#!/bin/bash
# tS-static.sh - checks without VMs: syntax, the crash pattern (R2-N5), booted_again (R2-B1),
# dmesg without serial.log (R2-N2), list before the first start (R2-N3), stop's kill races (R2-N6).
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase S"
run sha256sum "$NEW" "$R1" "$F/build/mkimage.sh" "$F/ORIG/build/mkimage.sh" "$F/build/provision.sh" "$F/README.md" "$F/ORIG/README.md"
for f in "$NEW" "$F/build/mkimage.sh" "$F/build/provision.sh"; do
	run bash -n "$f"
done

S=$LOG/static-run
rm -rf "$S"
mkdir -p "$S"

echo "### R2-N5: which lines each CRASH_RE matches ($(awk --version | head -n 1 | cut -d, -f1))"
cat > "$S/lines.txt" <<'EOF'
(XEN) [    1.457071] Panic on CPU 0:
(XEN) [  178.466174] Hardware Dom0 crashed: 'noreboot' set - not rebooting.
(XEN) [0000000311381d16] Panic on CPU 3:
(XEN) Panic on CPU 0:
(XEN) [2026-12-21 12:00:00.123] Hardware Dom0 crashed: rebooting machine in 5 seconds.
[  174.856860] Kernel panic - not syncing: sysrq triggered crash
Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)
(d1) [   12.345678] Panic on CPU 0:
(d2) Hardware Dom0 crashed
(d1) [    3.000000] Kernel panic - not syncing: test
a test printed: Panic on CPU 0
EOF
for s in "$R1" "$NEW"; do
	re=$(sed -n "s/^CRASH_RE='\(.*\)'\$/\1/p" "$s")
	echo "--- $(label "$s"): CRASH_RE='$re'"
	awk -v re="$re" '{ printf "%-6s %s\n", ($0 ~ re ? "match" : "-"), $0 }' "$S/lines.txt"
	echo
done

echo "### R2-N5: the crash line each script reports for round 1's serial logs (crash_after from byte 0)"
for f in serial-kitfix-2-bootpanic.log serial-kitfix-2-phaseB.log; do
	for s in "$R1" "$NEW"; do
		echo "$(label "$s"), $f: $(bash -c "$(grep '^CRASH_RE=' "$s"); $(fn "$s" crash_after); crash_after $R1LOG/$f 0")"
	done
	echo "this round, $f: GRUB loaded Xen $(bash -c "$(fn "$NEW" xen_loads); xen_loads $R1LOG/$f 0") times"
done
echo

echo "### R2-B1: booted_again on round 1's phase B log (Xen loaded at line 7, dom0 crash at 1032, loaded again at 1075 after the watchdog reset)"
src=$R1LOG/serial-kitfix-2-phaseB.log
after1=$(head -n 100 "$src" | wc -c)
before2=$(head -n 1074 "$src" | wc -c)
for n in recorded pending pending-early none; do
	mkdir -p "$S/$n"
	cp "$src" "$S/$n/serial.log"
done
printf 'boot_id=b1\nbuild=release\nbooted=2026-12-21T10:40:00Z\nserial_size=%s\n' "$after1" > "$S/recorded/boot"
printf 'boot_id=\nbuild=release\nbooted=\nserial_size=%s\n' "$before2" > "$S/pending/boot"
printf 'boot_id=\nbuild=release\nbooted=\nserial_size=0\n' > "$S/pending-early/boot"
echo "recorded:      boot answered at byte $after1, the second load comes later (a reset after the recorded boot)"
echo "pending:       a reboot from byte $before2 whose boot hasn't answered; the second load is that boot's own"
echo "pending-early: a reboot from byte 0 whose boot hasn't answered; both loads come later (a reset during that boot)"
echo "none:          no run/NAME/boot (a VM that the original script started)"
for s in "$R1" "$NEW"; do
	for n in recorded pending pending-early none; do
		# Round 1 has no xen_loads, so the functions go on separate lines.
		if bash -c "RUN=$S
$(fn "$s" boot_offset)
$(fn "$s" xen_loads)
$(fn "$s" booted_again)
booted_again $n"; then
			r=yes
		else
			r=no
		fi
		echo "$(label "$s"): $n -> booted again: $r"
	done
done
echo

echo "### R2-N2: dmesg on a VM whose QEMU never wrote serial.log (run/NAME/info only)"
mkdir -p "$S/kitfix-nolog"
printf 'image=xen44\nbuild=release\nport=22499\nstarted=2026-12-21T12:00:00Z\nxen_args=\n' > "$S/kitfix-nolog/info"
for s in "$R1" "$NEW"; do
	echo "--- $(label "$s")"
	run env XENLAB_RUN="$S" "$s" dmesg kitfix-nolog
done

echo "### R2-N3: list in a new XENLAB_RUN before its first start"
for s in "$R1" "$NEW"; do
	echo "--- $(label "$s")"
	run env XENLAB_RUN="$S/does-not-exist" "$s" list
done

echo "### R2-N6: QEMU exits between stop's signals (an exported kill() reports it; stop's sleep is skipped)"
# Case term: QEMU exits just as SIGTERM goes out; case kill: it ignores SIGTERM and exits just as SIGKILL goes out.
stop_race() {
	local s=$1 c=$2 n=kitfix-race pid
	mkdir -p "$S/$n"
	printf 'image=xen44\nbuild=release\nport=22498\nstarted=x\nxen_args=\n' > "$S/$n/info"
	: > "$S/$n/disk.qcow2"
	echo 22498 > "$S/$n/port"
	python3 -c 'import time; time.sleep(600)' "xenlab-$n,process=xenlab-$n" &
	pid=$!
	echo "$pid" > "$S/$n/qemu.pid"
	echo "--- $(label "$s"), case $c: stand-in QEMU pid $pid"
	(
		if [ "$c" = term ]; then
			kill() { case $1 in -0 | -9) builtin kill "$@" ;; *) builtin kill "$@"; return 1 ;; esac; }
		else
			kill() { case $1 in -0) return 0 ;; -9) builtin kill -9 "$2"; return 1 ;; *) return 0 ;; esac; }
		fi
		sleep() { :; }
		export -f kill sleep
		env XENLAB_RUN="$S" "$s" stop "$n"
	) 2>&1
	echo "[exit $?] left in run/$n: $(cd "$S/$n" && ls | tr '\n' ' ')"
	kill "$pid" 2> /dev/null
	wait "$pid" 2> /dev/null
	rm -rf "${S:?}/$n"
}
for s in "$R1" "$NEW"; do
	for c in term kill; do
		stop_race "$s" "$c"
	done
done
echo
stamp "phase S done"
