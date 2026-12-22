#!/usr/bin/python3
import argparse
import json
import os
import statistics
import subprocess
import time

CMDS = {"block": ["qvm-block", "ls"], "pci": ["qvm-pci", "ls"]}


def out(cmd):
    p = subprocess.run(
        cmd, capture_output=True, text=True, shell=isinstance(cmd, str)
    )
    return p.stdout.strip()


def restart():
    t0 = time.monotonic()
    subprocess.run(["systemctl", "restart", "qubesd"], check=True)
    while subprocess.run(["qvm-ls", "--raw-list"], capture_output=True).returncode != 0:
        time.sleep(0.05)
    return (time.monotonic() - t0) * 1000.0


def listing(kind):
    t0 = time.monotonic()
    p = subprocess.run(CMDS[kind], capture_output=True, text=True)
    dt = (time.monotonic() - t0) * 1000.0
    if p.returncode != 0:
        raise SystemExit(f"{CMDS[kind]} failed: {p.stderr}")
    return dt, p.stdout


def stats(s):
    return {
        "n": len(s),
        "median": round(statistics.median(s), 1),
        "min": round(min(s), 1),
        "max": round(max(s), 1),
    }


def collect_vm_inventory():
    raw = out(["qvm-ls", "--raw-data", "--fields=NAME,STATE,CLASS,virt_mode"])
    running = []
    paused = []
    counts_running = {"hvm": 0, "pvh": 0, "pv": 0, "adminvm": 0, "other": 0}
    for line in raw.splitlines():
        parts = line.split("|")
        if len(parts) < 4:
            continue
        name, state, klass, vmode = [p.strip() for p in parts[:4]]
        entry = {"name": name, "state": state, "class": klass, "virt_mode": vmode}
        if state == "Running":
            running.append(entry)
            if klass == "AdminVM":
                counts_running["adminvm"] += 1
            elif vmode.lower() in counts_running:
                counts_running[vmode.lower()] += 1
            else:
                counts_running["other"] += 1
        elif state == "Paused":
            paused.append(entry)
    return {
        "running_count": len(running),
        "paused_count": len(paused),
        "running_by_virt_mode": counts_running,
        "running_qubes": running,
        "paused_qubes": paused,
    }


def read_file_or(path, default=""):
    try:
        return open(path).read().strip()
    except OSError:
        return default


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--cold", type=int, default=10)
    ap.add_argument("--warm", type=int, default=20)
    ap.add_argument("--settle", type=float, default=5.0)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    inv = collect_vm_inventory()
    env = {
        "hostname": out(["hostname"]),
        "boot_id": read_file_or("/proc/sys/kernel/random/boot_id"),
        "dom0_ksm_run": read_file_or("/sys/kernel/mm/ksm/run", "missing"),
        "dom0_guest_type": read_file_or("/sys/hypervisor/guest_type", "missing"),
        "time_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "package": out(["rpm", "-q", "qubes-core-dom0"]),
        "admin_client_pkg": out(["rpm", "-q", "qubes-core-admin-client", "python3-qubesadmin"]),
        "pci_py_sha256": out("sha256sum /usr/lib/python3*/site-packages/qubes/ext/pci.py | cut -c1-16"),
        "block_py_sha256": out("sha256sum /usr/lib/python3*/site-packages/qubes/ext/block.py | cut -c1-16"),
        "qubes_defined": int(out("qvm-ls --raw-list | wc -l")),
        "qubes_running": inv["running_count"],
        "qubes_paused": inv["paused_count"],
        "running_by_virt_mode": inv["running_by_virt_mode"],
        "xen_domains": int(out("xl list | tail -n +2 | wc -l")),
        "libvirt_active": int(out("virsh -c xen:///system list --name | grep -c .")),
        "block_devices": int(out("qvm-block ls | tail -n +2 | wc -l")),
        "pci_devices": int(out("qvm-pci ls | tail -n +2 | wc -l")),
        "usb_devices": int(out("qvm-usb ls 2>/dev/null | tail -n +2 | wc -l") or 0),
        "free_memory_mb": int(out("xl info | awk '/^free_memory/{print $3}'")),
    }
    res = {
        "label": a.label,
        "env": env,
        "inventory": inv,
        "settle_s": a.settle,
        "restart_ms": [],
        "cold": {"block": [], "pci": []},
        "warm": {"block": [], "pci": []},
    }
    print(f"== {a.label}: running={env['qubes_running']} virt={env['running_by_virt_mode']} "
          f"xen={env['xen_domains']} libvirt={env['libvirt_active']} pkg={env['package']}", flush=True)
    for kind in ("block", "pci"):
        for i in range(a.cold):
            res["restart_ms"].append(restart())
            time.sleep(a.settle)
            dt, text = listing(kind)
            res["cold"][kind].append(dt)
            if i == 0:
                with open(os.path.join(a.out, f"{a.label}.{kind}.txt"), "w") as f:
                    f.write(text)
    res["restart_ms"].append(restart())
    time.sleep(a.settle)
    for kind in ("block", "pci"):
        listing(kind)
    for _ in range(a.warm):
        for kind in ("block", "pci"):
            res["warm"][kind].append(listing(kind)[0])
    res["summary"] = {
        "restart": stats(res["restart_ms"]),
        **{f"{c} {k}": stats(res[c][k]) for c in ("cold", "warm") for k in ("block", "pci")},
    }
    for k, v in res["summary"].items():
        print(f"  {k:12s} {v['median']:8.1f} ms ({v['min']}-{v['max']}, n={v['n']})", flush=True)
    with open(os.path.join(a.out, f"{a.label}.json"), "w") as f:
        json.dump(res, f, indent=1)


if __name__ == "__main__":
    main()
