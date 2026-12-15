#!/bin/bash
. kit/lib.sh
mkdir -p "$LOGS/1-official" "$LOGS/2-patched" "$LOGS/3-official-again"
exec > "$LOGS/run-all.txt" 2>&1
SWAPPED=0
restore() {
    if [ "$SWAPPED" = 1 ]; then
        bash "$K/swap.sh" official > "$LOGS/3-official-again/install.txt" 2>&1
        SWAPPED=0
        swaplog "SWAP END restored $(rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 | tr '\n' ' '); rpm -V lines: $(rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 | wc -l)"
    fi
}
trap restore EXIT
trap 'restore; exit 1' TERM INT HUP

ls "$D/rpms/patched"/qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64.rpm \
    "$D/rpms/official"/qubes-core-qrexec-4.3.15-1.fc41.x86_64.rpm > /dev/null || { echo "RPMS MISSING"; exit 1; }
echo "waiting for /root/LOCK $(ts)"
lock_main
echo "got /root/LOCK $(ts)"
quiet_host
install_policy
swaplog "LOCK taken: 29-$P.policy and $WHO in place; three runs follow (official, package swap to 4.3.15-1.pr263, official again)"
for q in relay work vault drop; do qvm-start --skip-if-running "$P-$q"; done

bash "$K/run.sh" 1-official full 8<&- 9<&-
tail -n 3 "$LOGS/1-official/progress.txt"

quiet_host
swaplog "SWAP START qubes-core-qrexec, -libs, -dom0 4.3.15-1.fc41 -> 4.3.15-1.pr263.fc41 (qubes-core-qrexec#263 on v4.3.15), policy daemon restart"
SWAPPED=1
bash "$K/swap.sh" patched > "$LOGS/2-patched/install.txt" 2>&1
tail -n 4 "$LOGS/2-patched/install.txt"
bash "$K/run.sh" 2-patched full 8<&- 9<&-
tail -n 3 "$LOGS/2-patched/progress.txt"

quiet_host
restore
tail -n 5 "$LOGS/3-official-again/install.txt"
bash "$K/run.sh" 3-official-again short 8<&- 9<&-
tail -n 3 "$LOGS/3-official-again/progress.txt"

echo "policy file still in place: $(sha256sum "/etc/qubes/policy.d/29-$P.policy" 2>&1)"
for q in work relay vault drop; do qvm-shutdown --wait --timeout 90 "$P-$q"; done
unlock_main
trap - EXIT TERM INT HUP
echo "RUN_ALL_DONE $(ts)"
