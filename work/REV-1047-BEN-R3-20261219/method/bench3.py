#!/usr/bin/python3
"""REV-1047-BEN-R3, R4.4 lab: first listing after a qubesd restart ("creating cache") against later listings
("with cache") for `qvm-block ls` and `qvm-pci ls`, plus the qubesd restart time. Run in dom0 as root with the
arm's qubes-core-dom0 package installed.

  bench3.py --label <name> --out <dir> [--cold N] [--warm M] [--settle S]

cold: N times: restart qubesd, time until the Admin API answers (restart time), wait S seconds so qubesd is
      idle again, time one `qvm-block ls`. Then N times the same with `qvm-pci ls`. Each command is the first
      listing of its qubesd process, so the PCI listing isn't preceded by a block listing and vice versa.
warm: one restart, S seconds, one untimed listing of each, then M timed listings of each, alternating.
"""
import argparse
import json
import os
import statistics
import subprocess
import time

CMDS = {"block": ["qvm-block", "ls"], "pci": ["qvm-pci", "ls"]}


def out(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, shell=isinstance(cmd, str)).stdout.strip()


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
    return {"n": len(s), "median": round(statistics.median(s), 1), "min": round(min(s), 1),
            "max": round(max(s), 1)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--cold", type=int, default=10)
    ap.add_argument("--warm", type=int, default=20)
    ap.add_argument("--settle", type=float, default=5.0)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    env = {
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "time_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "package": out(["rpm", "-q", "qubes-core-dom0"]),
        "pci_py_sha256": out("sha256sum /usr/lib/python3*/site-packages/qubes/ext/pci.py | cut -c1-16"),
        "block_py_sha256": out("sha256sum /usr/lib/python3*/site-packages/qubes/ext/block.py | cut -c1-16"),
        "qubes_defined": int(out("qvm-ls --raw-list | wc -l")),
        "qubes_running": int(out("qvm-ls --running --raw-list | wc -l")),
        "qubes_paused": int(out("qvm-ls --paused --raw-list | wc -l")),
        "xen_domains": int(out("xl list | tail -n +2 | wc -l")),
        "libvirt_active": int(out("virsh -c xen:///system list --name | grep -c .")),
        "block_devices": int(out("qvm-block ls | tail -n +2 | wc -l")),
        "pci_devices": int(out("qvm-pci ls | tail -n +2 | wc -l")),
        "free_memory_mb": int(out("xl info | awk '/^free_memory/{print $3}'")),
    }
    res = {"label": a.label, "env": env, "settle_s": a.settle, "restart_ms": [],
           "cold": {"block": [], "pci": []}, "warm": {"block": [], "pci": []}}
    print(f"== {a.label}: {env}", flush=True)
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
