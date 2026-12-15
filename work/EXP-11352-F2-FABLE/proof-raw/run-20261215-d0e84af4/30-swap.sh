#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
MODE=$1
PATCHED=$D/rpms/$(cat "$D/rpms/PATCHED-NAME")
STOCK=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
NETPY=/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
exec >> "$D/swap.log" 2>&1
echo "== swap to $MODE $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "before: $(rpm -q qubes-core-dom0)"
quiet() {
    local busy trans
    for _ in $(seq 1 300); do
        busy=$(pgrep -af '/usr/bin/qvm-(create|clone|start|remove|template|backup)( |$)' | grep -v "$P" | head -3)
        trans=$(qvm-ls --raw-data --fields NAME,STATE 2>/dev/null | grep -E 'Transient|Halting' | grep -v "^$P" | head -3)
        [ -z "$busy$trans" ] && return 0
        sleep 2
    done
    echo "other lanes still busy after 600 s: $busy $trans"
    return 1
}
quiet || { echo "REFUSED: another lane is creating, starting or stopping a qube"; exit 1; }
case $MODE in
    patched)
        if [ "$(rpm -q qubes-core-dom0)" != qubes-core-dom0-4.3.53-1.fc41.noarch ]; then echo "REFUSED: not the stock package"; exit 1; fi
        if [ -n "$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes)" ]; then echo "REFUSED: stock package modified: $(rpm -V qubes-core-dom0 | grep -v __pycache__)"; exit 1; fi
        sha256sum "$PATCHED"
        echo "$(date -u +%FT%TZ) EXP-11352-F2-FABLE SWAP $(basename "$PATCHED") (v4.3.53 + one commit in qubes/vm/mix/net.py; throwaway qubes e2e-f2f-*)" >> /root/e2e/SWAP.log
        rpm -Uvh "$PATCHED"; echo "rpm exit $?"
        ;;
    stock)
        sha256sum "$STOCK"; rpm -K "$STOCK"
        rpm -Uvh --oldpackage "$STOCK"; echo "rpm exit $?"
        ;;
esac
systemctl restart qubesd
for _ in $(seq 1 60); do qvm-ls --raw-data --fields NAME >/dev/null 2>&1 && break; sleep 1; done
echo "qubesd: $(systemctl is-active qubesd) since $(systemctl show qubesd -p ActiveEnterTimestamp --value); after: $(rpm -q qubes-core-dom0)"
echo "lines of the change in the installed net.py: $(grep -c 'attached=False' "$NETPY")"
echo "sha256 of the installed net.py: $(sha256sum "$NETPY" | cut -d' ' -f1)"
V=$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes)
echo "rpm -V (outside __pycache__ and /var/run/qubes): [$V]"
if [ "$MODE" = stock ]; then
    echo "$(date -u +%FT%TZ) EXP-11352-F2-FABLE SWAP END restored stock: $(rpm -q qubes-core-dom0) net.py sha256=$(sha256sum "$NETPY" | cut -c1-16) rpm-V=$([ -z "$V" ] && echo clean || echo "$V")" >> /root/e2e/SWAP.log
fi
echo "== swap end $(date -u +%FT%TZ)"
