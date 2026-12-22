#!/bin/bash
set -u
D=/root/qubes-bench
CA_MAIN=$D/rpms/qubes-core-dom0-4.4.1-1.r4main.fc41.noarch.rpm
CA_1047=$D/rpms/qubes-core-dom0-4.4.1-1.r4pr1047.fc41.noarch.rpm
CA_ARMC=$D/rpms/qubes-core-dom0-4.4.1-1.r4armc.fc41.noarch.rpm
CA_STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm

CAC_STOCK_CLI=/var/lib/qubes/updates/rpm/qubes-core-admin-client-4.4.3-1.68.fc41.noarch.rpm
CAC_STOCK_PY=/var/lib/qubes/updates/rpm/python3-qubesadmin-4.4.3-1.68.fc41.noarch.rpm
CAC_541_CLI=$D/rpms/qubes-core-admin-client-4.4.3-1.r4c541.fc41.noarch.rpm
CAC_541_PY=$D/rpms/python3-qubesadmin-4.4.3-1.r4c541.fc41.noarch.rpm

cd "$D"
mkdir -p results/concurrent logs
exec 9>"$D/run.lock"
flock -n 9 || { echo "another benchmark holds the lock"; exit 1; }
exec > >(tee -a "$D/logs/run_concurrent.log") 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)

wait_qubesd() {
    for _ in $(seq 120); do
        qvm-ls --raw-list >/dev/null 2>&1 && return 0
        sleep 0.5
    done
    return 1
}

restore_stock() {
    rpm -Uvh --oldpackage --replacepkgs "$CA_STOCK" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" >/dev/null 2>&1 || true
    systemctl restart qubesd || true
    wait_qubesd || true
    echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') (boot_id $BOOT)" >> "$D/SWAP.log"
}
trap restore_stock EXIT

echo "== run_concurrent start $(date -u +%FT%TZ) boot_id=$BOOT running=$(qvm-ls --running --raw-list | wc -l)"
[ "$(qvm-ls --running --raw-list | wc -l)" = "30" ] || { echo "expected 30 running qubes"; exit 1; }

install_arm() {
    local label=$1 ca_rpm=$2 cli_rpm=$3 py_rpm=$4
    rpm -Uvh --oldpackage --replacepkgs "$ca_rpm" "$cli_rpm" "$py_rpm" >/dev/null || { echo "install failed for $label"; exit 1; }
    systemctl restart qubesd
    wait_qubesd || { echo "qubesd did not answer for $label"; exit 1; }
    sleep 5
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') for $label (boot_id $BOOT)" >> "$D/SWAP.log"
}

reboot_frontends() {
    local pids=() q p
    for q in "$@"; do
        qvm-shutdown --force --wait --timeout 60 "$q" >/dev/null 2>&1 || true
    done
    for q in "$@"; do
        qvm-start --skip-if-running "$q" >>"$D/logs/vm-start.log" 2>&1 &
        pids+=($!)
        if [ "${#pids[@]}" -ge 2 ]; then
            for p in "${pids[@]}"; do wait "$p" || true; done
            pids=()
        fi
    done
    for p in "${pids[@]}"; do wait "$p" || true; done
    for q in "$@"; do
        qvm-check --running -q "$q" 2>/dev/null || qvm-start --skip-if-running "$q" >>"$D/logs/vm-start.log" 2>&1 || return 1
    done
    sleep 5
}

run_block() {
    local label=$1 ca_rpm=$2 cli_rpm=$3 py_rpm=$4 sfes=$5 lfes=$6
    install_arm "$label" "$ca_rpm" "$cli_rpm" "$py_rpm"
    [ "$(qvm-ls --running --raw-list | wc -l)" = "30" ] || { echo "not 30 running before $label"; exit 1; }
    python3 "$D/bench_concurrent_m2.py" \
        --label "$label" \
        --out "$D/results/concurrent" \
        --block sys-usb:sdd \
        --single-frontends "$sfes" \
        --loop-frontends "$lfes" \
        --cycles-per-front 3 \
        --delay 0.1 \
        --gap 3.0 \
        --idle 5.0 || { echo "bench_concurrent_m2 failed for $label"; exit 1; }
    echo "CONCURRENT_BLOCK_DONE $label $(date -u +%FT%TZ)"
}

run_block "armA-1" "$CA_MAIN" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh01,test-pvh02" "test-pvh03,test-pvh04"
run_block "armB-1" "$CA_1047" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh05,test-pvh06" "test-pvh07,test-pvh08"
run_block "armC-1" "$CA_ARMC" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh09,test-pvh10" "test-pvh11,test-pvh12"
run_block "armD-1" "$CA_ARMC" "$CAC_541_CLI"   "$CAC_541_PY"   "test-pvh13,test-pvh14" "test-pvh15,test-pvh16"

echo "== rebooting frontends p01..p16 before Round 2 =="
reboot_frontends test-pvh01 test-pvh02 test-pvh03 test-pvh04 test-pvh05 test-pvh06 test-pvh07 test-pvh08
reboot_frontends test-pvh09 test-pvh10 test-pvh11 test-pvh12 test-pvh13 test-pvh14 test-pvh15 test-pvh16

run_block "armA-2" "$CA_MAIN" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh01,test-pvh02" "test-pvh03,test-pvh04"
run_block "armB-2" "$CA_1047" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh05,test-pvh06" "test-pvh07,test-pvh08"
run_block "armC-2" "$CA_ARMC" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh09,test-pvh10" "test-pvh11,test-pvh12"
run_block "armD-2" "$CA_ARMC" "$CAC_541_CLI"   "$CAC_541_PY"   "test-pvh13,test-pvh14" "test-pvh15,test-pvh16"

trap - EXIT
restore_stock
echo "RUN_CONCURRENT_DONE $(date -u +%FT%TZ) installed=$(rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin | tr '\n' ' ')"
