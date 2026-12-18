#!/usr/bin/python3
"""Time `systemctl restart qubesd` until the Admin API answers (run in dom0 as root).

usage: restart2.py --label NAME --out DIR [--warmup 1] [--runs 10] [--pause 3]

Each run calls `systemctl restart qubesd`, which returns once the new qubesd
has sent READY=1, then runs `qvm-ls --raw-list` until it succeeds. From
systemd's monotonic timestamps (the same clock as time.monotonic()) each run
is split into: stop (old qubesd saves qubes.xml and exits), start (new
process start to READY=1) and answer (READY=1 to the first qvm-ls that
succeeds, which includes that qvm-ls). Before each run it records the dom0
load average and the number of running qubes; --pause seconds between runs.
"""
import argparse
import json
import os
import statistics
import subprocess
import time

PROPS = (
    "InactiveEnterTimestampMonotonic",
    "ExecMainStartTimestampMonotonic",
    "ActiveEnterTimestampMonotonic",
)


def summary(samples):
    s = sorted(samples)
    return {
        "n": len(s),
        "min": round(s[0], 1),
        "median": round(statistics.median(s), 1),
        "max": round(s[-1], 1),
    }


def one_run():
    with open("/proc/loadavg", encoding="ascii") as f:
        load = f.read().split()[0]
    running = len(subprocess.run(["xl", "list"], capture_output=True, text=True).stdout.splitlines()) - 1
    t0 = time.monotonic()
    subprocess.run(["systemctl", "restart", "qubesd"], check=True)
    while subprocess.run(["qvm-ls", "--raw-list"], capture_output=True).returncode:
        time.sleep(0.02)
    t_answer = time.monotonic()
    out = subprocess.run(
        ["systemctl", "show", "qubesd", "-p", ",".join(PROPS)],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    ts = {k: int(v) / 1e6 for k, v in (line.split("=", 1) for line in out.split())}
    return {
        "load1": float(load),
        "xl_domains": running,
        "total": (t_answer - t0) * 1000,
        "stop": (ts["InactiveEnterTimestampMonotonic"] - t0) * 1000,
        "start": (ts["ActiveEnterTimestampMonotonic"] - ts["ExecMainStartTimestampMonotonic"]) * 1000,
        "answer": (t_answer - ts["ActiveEnterTimestampMonotonic"]) * 1000,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--warmup", type=int, default=1)
    ap.add_argument("--runs", type=int, default=10)
    ap.add_argument("--pause", type=float, default=3)
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for _ in range(args.warmup):
        one_run()
        time.sleep(args.pause)
    runs = []
    for _ in range(args.runs):
        runs.append(one_run())
        time.sleep(args.pause)
    res = {
        "label": args.label,
        "date": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "package": subprocess.run(["rpm", "-q", "qubes-core-dom0"], capture_output=True, text=True).stdout.strip(),
        "qubes": len(subprocess.run(["qvm-ls", "--raw-list"], capture_output=True, text=True).stdout.split()),
        "running": len(subprocess.run(["qvm-ls", "--running", "--raw-list"], capture_output=True, text=True).stdout.split()),
        "runs": [{k: round(v, 2) for k, v in r.items()} for r in runs],
    }
    for part in ("total", "stop", "start", "answer"):
        res[part] = summary([r[part] for r in runs])
    with open(os.path.join(args.out, "restart-" + args.label + ".json"), "w") as f:
        json.dump(res, f, indent=1)
    print("== restart {label}: {package}, {qubes} qubes ({running} running)".format(**res))
    for part in ("total", "stop", "start", "answer"):
        print("   {:6} ms {}".format(part, res[part]))


if __name__ == "__main__":
    main()
