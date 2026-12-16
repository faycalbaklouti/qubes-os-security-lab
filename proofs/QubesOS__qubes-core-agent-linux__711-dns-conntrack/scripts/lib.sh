D=/root/lab
UP=uplink
CL=client
NET=test-netvm
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() {
    local vm=$1 rc i
    shift
    for i in 1 2 3; do
        timeout "${RT:-300}" qvm-run -q -p --no-gui -u root "$vm" "$*"
        rc=$?
        [ $rc -ne 125 ] && return $rc
        sleep 10
    done
    return $rc
}
put() { r "$1" "cat > $3" < "$2"; }
start() {
    local vm=$1 i
    qvm-check -q --running "$vm" 2>/dev/null || qvm-start -q "$vm" || return 1
    for i in $(seq 1 60); do
        timeout 60 qvm-run -q -p --no-gui -u root "$vm" true >/dev/null 2>&1 && return 0
        sleep 5
    done
    return 1
}
header() {
    say "$1"
    echo "dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run)"
    rpm -q qubes-core-dom0 xen-runtime
    xl info | grep xen_version
}
