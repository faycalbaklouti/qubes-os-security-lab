#!/bin/bash
# Stock arm, patched arm and stock arm again, under the host lock, with the
# same scripts and the same throwaway qubes.
set -u
cd "$(dirname "$0")"
. ./lib.sh
STOCK_PKG=qubes-core-dom0-4.3.53-1.fc41.noarch
TEST_PKG=qubes-core-dom0-4.3.53-2.f2fwipE.fc41.noarch
pkg() { rpm -q qubes-core-dom0; }
exec 9>/root/e2e/LOCK
echo "waiting for the host lock $(date -u +%FT%TZ)"
flock 9
echo "host lock taken $(date -u +%FT%TZ)"
T0=$(date +%s)
restore() {
    if [ "$(pkg)" != "$STOCK_PKG" ]; then
        ./30-swap.sh stock || echo "RESTORE FAILED"
        tail -8 swap.log
    fi
    echo "qubes-core-dom0 swaps in SWAP.log since the job started:"
    awk -v s="$(date -u -d @"$T0" +%FT%TZ)" '$1 >= s' /root/e2e/SWAP.log | grep -E 'qubes-core-dom0|EXP-11352-F2-FABLE' | cut -c1-200
    echo "JOB end $(date -u +%FT%TZ) pkg=$(pkg) rpmV=[$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes)]"
}
trap restore EXIT
echo "JOB start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) pkg=$(pkg) ksm=$(cat /sys/kernel/mm/ksm/run)"
for vm in "$FW1" "$FW2"; do
    qvm-start --skip-if-running "$vm" >/dev/null 2>&1
    echo "agent in $vm: $(qr "$vm" 'rpm -q qubes-core-agent-networking python3-qubesdb' | tr '\n' ' ')"
done
arm() {
    local a=$1 s
    shift
    for s in "$@"; do
        case $s in
            f2) ./10-f2.sh "$a" ;;
            fast) ./12-fast.sh "$a" ;;
            regress) ./20-regress.sh "$a" ;;
            regress2) ./22-regress2.sh "$a" ;;
            regress3) ./24-regress3.sh "$a" ;;
            ipv6) ./25-ipv6.sh "$a" ;;
            debian) ./26-debian.sh "$a" ;;
        esac
        echo "STEP-DONE $s:$a pkg=$(pkg)"
    done
}
[ "$(pkg)" = "$STOCK_PKG" ] || { echo "REFUSED: not the stock package at the start"; exit 1; }
arm stock-before f2 fast regress regress2 regress3 ipv6 debian
echo "$(date -u +%FT%TZ) EXP-11352-F2-FABLE SWAP START qubes-core-dom0 test build (patched arm, then stock again)" >> /root/e2e/SWAP.log
./30-swap.sh patched || { echo "swap to patched failed"; tail -5 swap.log; exit 1; }
tail -8 swap.log
[ "$(pkg)" = "$TEST_PKG" ] || { echo "REFUSED: the test build is not installed"; exit 1; }
arm patched f2 fast regress regress2 regress3 ipv6 debian
./30-swap.sh stock
tail -8 swap.log
[ "$(pkg)" = "$STOCK_PKG" ] || { echo "REFUSED: stock was not restored"; exit 1; }
arm stock-after f2 fast regress2 regress3
