#!/bin/bash
set -u
D=/root/qubes-bench
CA_MAIN=$D/rpms/qubes-core-dom0-4.4.1-1.r4main.fc41.noarch.rpm
CA_1047=$D/rpms/qubes-core-dom0-4.4.1-1.r4pr1047.fc41.noarch.rpm
CA_STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm

cd "$D"
mkdir -p results/hvm_mech logs
BOOT=$(cat /proc/sys/kernel/random/boot_id)

wait_qubesd() {
    for _ in $(seq 120); do
        qvm-ls --raw-list >/dev/null 2>&1 && return 0
        sleep 0.5
    done
    return 1
}

restore_stock() {
    rpm -Uvh --oldpackage --replacepkgs "$CA_STOCK" >/dev/null 2>&1 || true
    systemctl restart qubesd || true
    wait_qubesd || true
}
trap restore_stock EXIT

measure_scene() {
    local scene=$1
    echo "=== SCENE $scene $(date -u +%FT%TZ) ==="
    python3 - "$scene" "$D/results/hvm_mech/$scene.json" "$CA_MAIN" "$CA_1047" <<'PY'
import json, statistics, subprocess, sys, time

scene, outp, ca_main, ca_1047 = sys.argv[1:5]

def out(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, shell=isinstance(cmd, str)).stdout.strip()

def xl_times():
    res = {}
    for line in out("xl list").splitlines()[1:]:
        parts = line.split()
        if len(parts) >= 6:
            res[parts[0]] = {"id": int(parts[1]), "mem": int(parts[2]), "vcpus": int(parts[3]), "state": parts[4], "time_s": float(parts[5])}
    return res

t_a = xl_times()
m0 = time.monotonic()
time.sleep(10.0)
t_b = xl_times()
dt_wall = time.monotonic() - m0

cpu_deltas = {}
for name, b in t_b.items():
    if name in t_a:
        cpu_deltas[name] = round((b["time_s"] - t_a[name]["time_s"]) / dt_wall * 100.0, 1)

xmldesc = json.loads(out(["python3", "/root/qubes-bench/xmldesc_microbench.py"]))

arms = {}
for arm_name, rpm_path in [("main", ca_main), ("pr1047", ca_1047)]:
    subprocess.run(["rpm", "-Uvh", "--oldpackage", "--replacepkgs", rpm_path], check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["systemctl", "restart", "qubesd"], check=True)
    while subprocess.run(["qvm-ls", "--raw-list"], capture_output=True).returncode != 0:
        time.sleep(0.05)
    time.sleep(4.0)
    res_arm = {}
    for kind, cmd in [("block", ["qvm-block", "ls"]), ("pci", ["qvm-pci", "ls"])]:
        subprocess.run(cmd, check=True, capture_output=True)
        vals = []
        for _ in range(10):
            t0 = time.monotonic()
            subprocess.run(cmd, check=True, capture_output=True)
            vals.append(round((time.monotonic() - t0) * 1000.0, 2))
        res_arm[kind] = {
            "samples_ms": vals,
            "median": round(statistics.median(vals), 1),
            "min": round(min(vals), 1),
            "max": round(max(vals), 1),
        }
    import threading
    fe = "test-pvh01" if arm_name == "main" else "test-pvh02"
    conc = []
    for _ in range(2):
        for op in ("attach", "detach"):
            box = {}
            def fire():
                time.sleep(0.1)
                t0 = time.monotonic()
                subprocess.run(["qvm-ls", "--raw-list"], check=True, capture_output=True)
                box["ls_ms"] = round((time.monotonic() - t0) * 1000.0, 2)
            th = threading.Thread(target=fire)
            th.start()
            t0 = time.monotonic()
            p = subprocess.run(["qvm-block", op, fe, "sys-usb:sdd"], capture_output=True, text=True)
            op_ms = round((time.monotonic() - t0) * 1000.0, 2)
            th.join()
            conc.append({"op": op, "fe": fe, "op_ms": op_ms, "ls_ms": box["ls_ms"], "rc": p.returncode})
            if p.returncode != 0:
                raise SystemExit(f"scene {scene} {arm_name} {op} failed: {p.stderr}")
            time.sleep(2.0)
    res_arm["concurrent_raw_ls"] = conc
    arms[arm_name] = res_arm

data = {
    "scene": scene,
    "running": int(out("qvm-ls --running --raw-list | wc -l")),
    "xen_domains": int(out("xl list | tail -n +2 | wc -l")),
    "libvirt_active": int(out("virsh -c xen:///system list --name | grep -c .")),
    "free_memory_mb": int(out("xl info | awk '/^free_memory/{print $3}'")),
    "wall_s": round(dt_wall, 3),
    "cpu_pct_by_domain": cpu_deltas,
    "total_guest_cpu_pct": round(sum(v for k, v in cpu_deltas.items() if k != "Domain-0"), 1),
    "dom0_cpu_pct": cpu_deltas.get("Domain-0", 0.0),
    "xmldesc_summary": xmldesc["summary"],
    "warm_listings": arms,
}
json.dump(data, open(outp, "w"), indent=1)
print(json.dumps({k: data[k] for k in ("scene", "running", "xen_domains", "libvirt_active", "free_memory_mb", "dom0_cpu_pct", "total_guest_cpu_pct", "xmldesc_summary", "warm_listings")}, indent=2), flush=True)
PY
}

refresh_p01_p02() {
    for q in test-pvh01 test-pvh02; do
        qvm-shutdown --force --wait --timeout 60 "$q" >/dev/null 2>&1 || true
        qvm-start --skip-if-running "$q" >/dev/null 2>&1
    done
    sleep 5
}

CA_ARMC=$D/rpms/qubes-core-dom0-4.4.1-1.r4armc.fc41.noarch.rpm
python3 - "$D/results/hvm_mech/restart_armABC.json" "$CA_MAIN" "$CA_1047" "$CA_ARMC" <<'PY'
import json, statistics, subprocess, sys, time
outp, ca_main, ca_1047, ca_armc = sys.argv[1:5]
res = {}
for name, rpm in [("armA_main", ca_main), ("armB_1047", ca_1047), ("armC_stack", ca_armc)]:
    subprocess.run(["rpm", "-Uvh", "--oldpackage", "--replacepkgs", rpm], check=True, stdout=subprocess.DEVNULL)
    vals = []
    for _ in range(8):
        t0 = time.monotonic()
        subprocess.run(["systemctl", "restart", "qubesd"], check=True)
        while subprocess.run(["qvm-ls", "--raw-list"], capture_output=True).returncode != 0:
            time.sleep(0.05)
        vals.append(round((time.monotonic() - t0) * 1000.0, 1))
        time.sleep(2.0)
    res[name] = {"samples_ms": vals, "median": round(statistics.median(vals), 1), "min": min(vals), "max": max(vals)}
json.dump(res, open(outp, "w"), indent=1)
print("=== RESTART ARM A/B/C (30 running PVH-heavy) ===")
print(json.dumps(res, indent=2), flush=True)
PY

refresh_p01_p02
measure_scene "pvh27_hvm2"

for i in $(seq -w 13 22); do
    qvm-kill "test-pvh$i" >/dev/null 2>&1 || true
done
sleep 3

for i in $(seq -w 1 10); do
    q="booted-hvm$i"
    qvm-check -q "$q" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label gray \
        --property virt_mode=hvm --property memory=400 --property maxmem=0 \
        --property vcpus=1 --property netvm= --property guivm= --property audiovm= "$q"
done
for i in $(seq -w 1 10); do
    qvm-start --skip-if-running "booted-hvm$i" >/dev/null 2>&1 &
    if [ $((10#$i % 2)) -eq 0 ]; then wait; fi
done
wait
for i in $(seq -w 1 10); do
    qvm-check --running -q "booted-hvm$i" 2>/dev/null || qvm-start --skip-if-running "booted-hvm$i"
done
refresh_p01_p02
sleep 10
measure_scene "pvh17_hvm12_booted"

for i in $(seq -w 1 10); do
    qvm-kill "booted-hvm$i" >/dev/null 2>&1 || true
done
sleep 3

for i in $(seq -w 1 10); do
    q="firmware-hvm$i"
    qvm-check -q "$q" 2>/dev/null || qvm-create --class StandaloneVM --label gray \
        --property virt_mode=hvm --property kernel= --property memory=128 --property maxmem=0 \
        --property netvm= --property guivm= --property audiovm= "$q"
done
for i in $(seq -w 1 10); do
    qvm-start --skip-if-running "firmware-hvm$i" >/dev/null 2>&1
done
refresh_p01_p02
sleep 10
measure_scene "pvh17_hvm12_noos"

for i in $(seq -w 1 10); do
    qvm-kill "firmware-hvm$i" >/dev/null 2>&1 || true
done

trap - EXIT
restore_stock
echo "HVM_MECH_DONE $(date -u +%FT%TZ)"
