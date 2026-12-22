#!/bin/bash
set -u
D=/root/qubes-bench
MAIN=$D/rpms/qubes-core-dom0-4.4.1-1.r4main.fc41.noarch.rpm
PR=$D/rpms/qubes-core-dom0-4.4.1-1.r4pr1047.fc41.noarch.rpm
STOCK=qubes-core-dom0-4.4.1-1.99.fc41.noarch
STOCK_RPM=/var/lib/qubes/updates/rpm/$STOCK.rpm
cd "$D"
mkdir -p results/pvh logs
exec 9>"$D/run.lock"
flock -n 9 || { echo "run_pvh already running"; exit 1; }
exec > >(tee -a "$D/logs/run_pvh.log") 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
echo "== run_pvh start $(date -u +%FT%TZ) boot_id=$BOOT dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo missing) stock=$STOCK"
[ -f "$STOCK_RPM" ] || { echo "no $STOCK_RPM"; exit 1; }
trap 'rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null; systemctl restart qubesd; echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) on exit (boot_id $BOOT)" >> "$D/SWAP.log"' EXIT

qvm-shutdown --force --wait --timeout 60 test-pvh01 2>/dev/null || true
qvm-prefs test-pvh01 vcpus 1 2>/dev/null || true

for i in $(seq -w 1 22); do
    q="test-pvh$i"
    if ! qvm-check -q "$q" 2>/dev/null; then
        qvm-create --class AppVM --template fedora-44-xfce --label gray \
            --property virt_mode=pvh --property memory=300 --property maxmem=0 \
            --property vcpus=1 --property netvm= --property guivm= --property audiovm= "$q" \
            || { echo "create $q failed"; exit 1; }
    fi
done

start_batch() {
    local pids=() q rc=0
    for q in "$@"; do
        qvm-start --skip-if-running "$q" >>"$D/logs/vm-start.log" 2>&1 &
        pids+=($!)
        if [ "${#pids[@]}" -ge 2 ]; then
            for p in "${pids[@]}"; do wait "$p" || rc=1; done
            pids=()
        fi
    done
    for p in "${pids[@]}"; do wait "$p" || rc=1; done
    return "$rc"
}

level() {
    local want=$1 base=8 extra i q to_start=()
    extra=$((want - base))
    for i in $(seq 1 22); do
        q="test-pvh$(printf %02d "$i")"
        if [ "$i" -le "$extra" ]; then
            to_start+=("$q")
        else
            qvm-kill "$q" >/dev/null 2>&1 || true
        fi
    done
    if [ "${#to_start[@]}" -gt 0 ]; then
        if ! start_batch "${to_start[@]}"; then
            echo "start_batch had a non-zero exit at level $want; retrying missing qubes sequentially"
            for q in "${to_start[@]}"; do
                qvm-check --running -q "$q" 2>/dev/null || qvm-start --skip-if-running "$q" >>"$D/logs/vm-start.log" 2>&1 || { echo "retry start $q failed"; exit 1; }
            done
        fi
    fi
    sleep 10
    local run_n xen_n free_m
    run_n=$(qvm-ls --running --raw-list | wc -l)
    xen_n=$(xl list | tail -n +2 | wc -l)
    free_m=$(xl info | awk '/^free_memory/{print $3}')
    echo "== level $want: running=$run_n xen_domains=$xen_n free_mb=$free_m"
    qvm-ls --raw-data --fields=NAME,STATE,CLASS,virt_mode | grep '|Running|' | awk -F'|' '{c[$4]++} END{for(k in c) printf "  virt_mode[%s]=%d\n", k, c[k]}' | sort
}

arm() {
    local label=$1 rpm_path=$2
    rpm -Uvh --oldpackage --replacepkgs "$rpm_path" > /dev/null || { echo "install $rpm_path failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) for $label (boot_id $BOOT)" >> "$D/SWAP.log"
    python3 "$D/bench_pvh_listings.py" --label "$label" --out "$D/results/pvh" --cold 10 --warm 20 --settle 5.0
}

LEVELS="${*:-8 10 20 30}"
for n in $LEVELS; do
    level "$n"
    actual=$(qvm-ls --running --raw-list | wc -l)
    if [ "$actual" != "$n" ]; then
        echo "level $n not reached (got $actual)"
        qvm-ls --running --raw-list
        exit 1
    fi
    arm "pvh-r$n-main-a" "$MAIN"
    arm "pvh-r$n-pr-a" "$PR"
    arm "pvh-r$n-main-b" "$MAIN"
    arm "pvh-r$n-pr-b" "$PR"
    echo "LEVEL_DONE $n $(date -u +%FT%TZ)"
done

trap - EXIT
rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null || echo "RESTORE FAILED"
systemctl restart qubesd
echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> "$D/SWAP.log"
echo "RUN_PVH_DONE $(date -u +%FT%TZ) installed=$(rpm -q qubes-core-dom0) running=$(qvm-ls --running --raw-list | wc -l)"
