# shellcheck shell=bash disable=SC2034
# Helpers shared by the lab scripts in dom0 (sourced).
DF=/etc/lvm/devices/system.devices
NH=(); pvs --nohints >/dev/null 2>&1 && NH=(--nohints)
wait_qrexec() { local i; for i in $(seq 1 150); do timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1 && return 0; sleep 2; done; echo "   WARN: no qrexec answer from $1"; return 1; }
wait_written() { local i; for i in $(seq 1 150); do timeout 15 qvm-run -p -u root "$1" 'dmesg | grep -q "volume group written"' >/dev/null 2>&1 && return 0; sleep 2; done; echo "   WARN: $1 has not written its volume group"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
devfile() {
    if [ -e $DF ]; then
        grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
        [ "$(grep -c '^IDTYPE=' $DF)" = 0 ] && echo "   (the file exists and has no entry)"
    else
        echo "   (no devices file)"
    fi
    return 0
}
# One real run of stage 5 without the per-template step; prints the LVM step of its output.
finalize() {
    qubes-dist-upgrade --releasever=4.3 --finalize --skip-template-upgrade --skip-standalone-upgrade --keep-running work --assumeyes < /dev/null > /root/t/run/finalize.raw 2>&1
    local rc=$?
    python3 /root/t/clean-log.py /root/t/run/finalize.raw | sed -n '/Creating LVM devices cache/,/Updating PCI device IDs/p' | sed 's/^/   | /'
    echo "   --finalize exit status: $rc"
}
