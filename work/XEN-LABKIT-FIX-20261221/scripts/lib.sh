# lib.sh - shared settings of the XEN-LABKIT-FIX tests on the lab host (sourced).
F=/srv/qubes-lab/xenlab-fix
K=/srv/qubes-lab/xenlab
LOG=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-FIX-20261221/tests
export XENLAB_RUN=$F/run
NEW=$F/bin/xenlab
OLD=$F/test/xenlab-orig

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
	echo "=== $* at $(date -u +%FT%TZ) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
}

# Print the pid of the process that listens on 127.0.0.1:$1.
port_owner() {
	ss -Htlnp "sport = :$1" | grep -o 'pid=[0-9]*' | head -n 1 | cut -d= -f2
}

# Wait up to $2 seconds until VM $1 of the new script answers ssh.
wait_ssh() {
	local t0=$SECONDS
	until "$NEW" ssh "$1" true < /dev/null 2> /dev/null; do
		[ $((SECONDS - t0)) -lt "$2" ] || { echo "no ssh to $1 after $2 s"; return 1; }
		sleep 2
	done
	echo "$1 answers ssh after $((SECONDS - t0)) s"
}

# Print function $1 of the new script verbatim, for tests that run it alone.
fn() {
	sed -n "/^$1() {/,/^}/p" "$NEW"
}
