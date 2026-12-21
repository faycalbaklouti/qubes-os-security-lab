# shellcheck shell=bash disable=SC2034 # sourced; the scripts that source it use the settings
# lib.sh - shared settings of the XEN-LABKIT-FIX2 tests on the lab host (sourced).
F=/srv/qubes-lab/xenlab-fix2
K=/srv/qubes-lab/xenlab
L=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX2-20261221
LOG=$L/tests
R1LOG=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX-20261221/tests
export XENLAB_RUN=$LOG/run-kitfix
NEW=$F/bin/xenlab
R1=$F/ORIG/bin/xenlab
OLD=$L/scripts/xenlab-orig

run() {
	echo "\$ $*"
	"$@" 2>&1
	echo "[exit $?]"
	echo
}

run_timed() {
	local t0=$SECONDS rc
	echo "\$ $*"
	"$@" 2>&1
	rc=$?
	echo "[exit $rc after $((SECONDS - t0)) s]"
	echo
}

stamp() {
	echo "=== $* at $(date -u +%FT%TZ) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), ksm/run $(cat /sys/kernel/mm/ksm/run)"
}

ts() {
	date -u +%T.%3N
}

# Name the script $1 in the logs.
label() {
	case $1 in
	"$NEW") echo "this round" ;;
	"$R1") echo "round 1" ;;
	"$OLD") echo "original" ;;
	*) echo "$1" ;;
	esac
}

# Wait up to $2 seconds until VM $1 answers ssh.
wait_ssh() {
	local t0=$SECONDS
	until "$NEW" ssh "$1" true < /dev/null 2> /dev/null; do
		[ $((SECONDS - t0)) -lt "$2" ] || { echo "no ssh to $1 after $2 s"; return 1; }
		sleep 2
	done
	echo "$1 answers ssh after $((SECONDS - t0)) s"
}

# Run "${@:2}" every 0.05 s until it succeeds, for at most $1 seconds.
poll() {
	local t=$1 t0=$SECONDS
	shift
	until "$@"; do
		[ $((SECONDS - t0)) -lt "$t" ] || { echo "--- $(ts) gave up after $t s waiting for: $*"; return 1; }
		sleep 0.05
	done
}

# Print function $2 of script $1 verbatim, for tests that run it alone.
fn() {
	sed -n "/^$2() {/,/^}/p" "$1"
}

# Print how often GRUB loaded Xen in VM $1's serial.log after byte $2.
loads() {
	tail -c +"$(($2 + 1))" "$XENLAB_RUN/$1/serial.log" | tr -d '\r' | grep -ac '^Loading Xen '
}

# Print the QEMU processes of kit VM $1, whatever their run directory.
qemus() {
	pgrep -fa "^qemu-system-x86_64 -name xenlab-$1," | cut -c1-70 || echo "no QEMU for $1"
}
