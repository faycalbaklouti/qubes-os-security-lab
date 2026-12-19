#!/usr/bin/python3
"""REV-1047-BEN-R3, R4.4 lab: how long qubesd stays busy while a USB storage device of sys-usb is attached to and
detached from a qube (qubes-issues#9902, #10569). Run in dom0 as root with the arm's package installed.

  attach3.py --label <name> --out <dir> --frontend <qube> --block <sys-usb:sdX> [--usb <sys-usb:port>] [--cycles N]

A second thread calls `qvm-ls --raw-list` (admin.vm.List) back to back the whole time, the way a GUI client keeps
asking qubesd while it waits; its longest call is how long other clients wait. 10 s without attaching come first
(idle), then N cycles of `qvm-block attach` and `qvm-block detach` (and `qvm-usb attach`/`detach` if --usb is given).
"""
import argparse
import json
import os
import statistics
import subprocess
import threading
import time


def run(cmd):
    t0 = time.monotonic()
    p = subprocess.run(cmd, capture_output=True, text=True)
    return (time.monotonic() - t0) * 1000.0, p.returncode, p.stderr.strip()


class Prober(threading.Thread):
    def __init__(self):
        super().__init__(daemon=True)
        self.samples = []
        self.phase = "idle"
        self.stop = False

    def run(self):
        while not self.stop:
            dt, _, _ = run(["qvm-ls", "--raw-list"])
            self.samples.append((self.phase, dt))


def stats(s):
    return {"n": len(s), "median": round(statistics.median(s), 1), "min": round(min(s), 1),
            "max": round(max(s), 1)} if s else {"n": 0}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--frontend", required=True)
    ap.add_argument("--block", required=True)
    ap.add_argument("--usb")
    ap.add_argument("--cycles", type=int, default=10)
    a = ap.parse_args()
    res = {"label": a.label, "package": subprocess.run(["rpm", "-q", "qubes-core-dom0"], capture_output=True,
                                                         text=True).stdout.strip(),
           "running": int(subprocess.run("qvm-ls --running --raw-list | wc -l", shell=True, capture_output=True,
                                         text=True).stdout), "ops": {}, "errors": []}
    pairs = [("block", ["qvm-block", "attach", a.frontend, a.block], ["qvm-block", "detach", a.frontend, a.block])]
    if a.usb:
        pairs.append(("usb", ["qvm-usb", "attach", a.frontend, a.usb], ["qvm-usb", "detach", a.frontend, a.usb]))
    probe = Prober()
    probe.start()
    time.sleep(10)
    for name, att, det in pairs:
        probe.phase = name
        for op, cmd in (("attach", att), ("detach", det)):
            res["ops"][f"{name} {op}"] = []
        for _ in range(a.cycles):
            for op, cmd in (("attach", att), ("detach", det)):
                dt, rc, err = run(cmd)
                res["ops"][f"{name} {op}"].append(dt)
                if rc:
                    res["errors"].append(f"{' '.join(cmd)}: rc={rc} {err}")
                    probe.stop = True
                    raise SystemExit(f"{a.label}: {res['errors'][-1]}")
                time.sleep(5)
        probe.phase = "between"
        time.sleep(3)
    probe.stop = True
    probe.join()
    res["probe"] = {ph: [dt for p, dt in probe.samples if p == ph] for ph in ("idle", "block", "usb")}
    res["summary"] = {k: stats(v) for k, v in res["ops"].items()}
    res["summary"].update({f"qvm-ls during {k}": stats(v) for k, v in res["probe"].items()})
    for k, v in res["summary"].items():
        print(f"  {a.label} {k:22s} {v}", flush=True)
    for e in res["errors"][:5]:
        print(f"  ERROR {e}", flush=True)
    os.makedirs(a.out, exist_ok=True)
    with open(os.path.join(a.out, f"{a.label}.json"), "w") as f:
        json.dump(res, f, indent=1)


if __name__ == "__main__":
    main()
