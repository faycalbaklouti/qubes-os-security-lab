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
mkdir -p results/profile logs
BOOT=$(cat /proc/sys/kernel/random/boot_id)

wait_qubesd() {
    for _ in $(seq 120); do
        qvm-ls --raw-list >/dev/null 2>&1 && return 0
        sleep 0.5
    done
    return 1
}

cleanup_profile() {
    rm -f /run/systemd/system/qubesd.service.d/99-r4-profile.conf
    systemctl daemon-reload
    rpm -Uvh --oldpackage --replacepkgs "$CA_STOCK" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" >/dev/null 2>&1 || true
    systemctl restart qubesd || true
    wait_qubesd || true
    echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin | tr '\n' ' ') after profile (boot_id $BOOT)" >> "$D/SWAP.log"
}
trap cleanup_profile EXIT

profile_arm() {
    local label=$1 ca_rpm=$2 cli_rpm=$3 py_rpm=$4 fe=$5
    local logf="$D/results/profile/qubesd-$label.jsonl"
    rm -f /run/systemd/system/qubesd.service.d/99-r4-profile.conf "$logf"
    systemctl daemon-reload
    rpm -Uvh --oldpackage --replacepkgs "$ca_rpm" "$cli_rpm" "$py_rpm" >/dev/null
    mkdir -p /run/systemd/system/qubesd.service.d
    cat > /run/systemd/system/qubesd.service.d/99-r4-profile.conf <<EOF
[Service]
ExecStart=
ExecStart=/usr/bin/python3 /root/qubes-bench/profile_qubesd_concurrent.py $logf
EOF
    systemctl daemon-reload
    systemctl restart qubesd
    wait_qubesd || { echo "profiled qubesd failed for $label"; exit 1; }
    sleep 3
    echo "=== profiling $label on $fe ==="
    python3 - "$fe" "$D/results/profile/client-$label.json" <<'PY'
import json, subprocess, sys, threading, time
fe, outp = sys.argv[1], sys.argv[2]

def run_t(cmd):
    t0 = time.monotonic()
    p = subprocess.run(cmd, capture_output=True, text=True)
    t1 = time.monotonic()
    return {"cmd": cmd, "t0": t0, "t1": t1, "ms": round((t1 - t0) * 1000.0, 2), "rc": p.returncode, "err": p.stderr.strip()}

recs = []
for ls_cmd in (["qvm-ls"], ["qvm-ls", "--raw-list"]):
    for op in ("attach", "detach"):
        box = {}
        def fire():
            time.sleep(0.1)
            box["ls"] = run_t(ls_cmd)
        th = threading.Thread(target=fire)
        th.start()
        op_r = run_t(["qvm-block", op, fe, "sys-usb:sdd"])
        th.join()
        recs.append({"op": op, "op_res": op_r, "ls_res": box["ls"]})
        if op_r["rc"] != 0:
            raise SystemExit(f"failed {op}: {op_r['err']}")
        time.sleep(2.0)

json.dump(recs, open(outp, "w"), indent=1)
for r in recs:
    print(f"  {r['op']:6s} op={r['op_res']['ms']:7.1f} ms | {r['ls_res']['cmd']} = {r['ls_res']['ms']:7.1f} ms")
PY
    rm -f /run/systemd/system/qubesd.service.d/99-r4-profile.conf
    systemctl daemon-reload
}

profile_arm "armA-main" "$CA_MAIN" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh20"
profile_arm "armB-1047" "$CA_1047" "$CAC_STOCK_CLI" "$CAC_STOCK_PY" "test-pvh21"

trap - EXIT
cleanup_profile
echo "PROFILE_DONE $(date -u +%FT%TZ)"
