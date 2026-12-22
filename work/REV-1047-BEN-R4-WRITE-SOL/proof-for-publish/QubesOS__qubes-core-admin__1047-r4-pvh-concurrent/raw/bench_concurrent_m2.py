#!/usr/bin/python3
import argparse
import json
import os
import statistics
import subprocess
import threading
import time


def out(cmd):
    return subprocess.run(
        cmd, capture_output=True, text=True, shell=isinstance(cmd, str)
    ).stdout.strip()


def run_timed(cmd):
    t0 = time.monotonic()
    p = subprocess.run(cmd, capture_output=True, text=True)
    t1 = time.monotonic()
    return {
        "cmd": cmd,
        "t0": t0,
        "t1": t1,
        "ms": round((t1 - t0) * 1000.0, 2),
        "rc": p.returncode,
        "err": p.stderr.strip(),
    }


def stats(vals):
    if not vals:
        return {"n": 0}
    return {
        "n": len(vals),
        "median": round(statistics.median(vals), 1),
        "min": round(min(vals), 1),
        "max": round(max(vals), 1),
    }


def overlap_ms(a0, a1, b0, b1):
    ov = min(a1, b1) - max(a0, b0)
    return max(0.0, ov * 1000.0)


def run_single_shot_phase(frontends, block_dev, ls_cmd, cycles_per_front, delay_s, gap_s):
    records = []
    for fe in frontends:
        for cyc in range(cycles_per_front):
            for op in ("attach", "detach"):
                op_cmd = ["qvm-block", op, fe, block_dev]
                ls_box = {}

                def fire_ls():
                    time.sleep(delay_s)
                    ls_box["res"] = run_timed(ls_cmd)

                th = threading.Thread(target=fire_ls)
                th.start()
                op_res = run_timed(op_cmd)
                th.join()
                ls_res = ls_box["res"]
                ov = overlap_ms(op_res["t0"], op_res["t1"], ls_res["t0"], ls_res["t1"])
                rec = {
                    "frontend": fe,
                    "cycle": cyc,
                    "op": op,
                    "op_t0": op_res["t0"],
                    "op_t1": op_res["t1"],
                    "op_ms": op_res["ms"],
                    "op_rc": op_res["rc"],
                    "op_err": op_res["err"],
                    "ls_cmd": ls_cmd,
                    "ls_t0": ls_res["t0"],
                    "ls_t1": ls_res["t1"],
                    "ls_ms": ls_res["ms"],
                    "ls_rc": ls_res["rc"],
                    "ls_err": ls_res["err"],
                    "ls_start_offset_ms": round((ls_res["t0"] - op_res["t0"]) * 1000.0, 2),
                    "overlap_ms": round(ov, 2),
                    "overlapped": ov > 0.0,
                }
                records.append(rec)
                if op_res["rc"] != 0:
                    raise SystemExit(f"Single-shot {op} on {fe} failed: {op_res['err']}")
                time.sleep(gap_s)
    return records


def run_loop_phase(frontends, block_dev, ls_cmd, cycles_per_front, idle_s, gap_s):
    stop_ev = threading.Event()
    ls_samples = []

    def loop_worker():
        while not stop_ev.is_set():
            ls_samples.append(run_timed(ls_cmd))

    th = threading.Thread(target=loop_worker)
    th.start()
    idle_t0 = time.monotonic()
    time.sleep(idle_s)
    idle_t1 = time.monotonic()

    ops = []
    try:
        for fe in frontends:
            for cyc in range(cycles_per_front):
                for op in ("attach", "detach"):
                    op_res = run_timed(["qvm-block", op, fe, block_dev])
                    op_res["frontend"] = fe
                    op_res["cycle"] = cyc
                    op_res["op"] = op
                    ops.append(op_res)
                    if op_res["rc"] != 0:
                        raise SystemExit(f"Loop {op} on {fe} failed: {op_res['err']}")
                    time.sleep(gap_s)
    finally:
        time.sleep(1.0)
        stop_ev.set()
        th.join()

    classified = []
    for s in ls_samples:
        ov_attach = []
        ov_detach = []
        for o in ops:
            ov = overlap_ms(o["t0"], o["t1"], s["t0"], s["t1"])
            if ov > 0.0:
                if o["op"] == "attach":
                    ov_attach.append((o["frontend"], o["cycle"], round(ov, 2)))
                else:
                    ov_detach.append((o["frontend"], o["cycle"], round(ov, 2)))
        if ov_attach and ov_detach:
            tag = "both"
        elif ov_attach:
            tag = "attach"
        elif ov_detach:
            tag = "detach"
        elif s["t1"] <= idle_t1 and s["t0"] >= idle_t0:
            tag = "idle"
        else:
            tag = "between"
        classified.append({
            "t0": s["t0"],
            "t1": s["t1"],
            "ms": s["ms"],
            "rc": s["rc"],
            "tag": tag,
            "ov_attach": ov_attach,
            "ov_detach": ov_detach,
        })
    return {"ops": ops, "ls_samples": classified, "idle_window": [idle_t0, idle_t1]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--block", default="sys-usb:sdd")
    ap.add_argument("--single-frontends", required=True, help="comma-separated frontends for Mode 2a")
    ap.add_argument("--loop-frontends", required=True, help="comma-separated frontends for Mode 2b")
    ap.add_argument("--cycles-per-front", type=int, default=3)
    ap.add_argument("--delay", type=float, default=0.1)
    ap.add_argument("--gap", type=float, default=3.0)
    ap.add_argument("--idle", type=float, default=5.0)
    a = ap.parse_args()

    os.makedirs(a.out, exist_ok=True)
    single_fes = [x.strip() for x in a.single_frontends.split(",") if x.strip()]
    loop_fes = [x.strip() for x in a.loop_frontends.split(",") if x.strip()]

    env = {
        "hostname": out(["hostname"]),
        "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip(),
        "dom0_ksm_run": open("/sys/kernel/mm/ksm/run").read().strip()
        if os.path.exists("/sys/kernel/mm/ksm/run") else "missing",
        "time_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "qubes_core_dom0": out(["rpm", "-q", "qubes-core-dom0"]),
        "qubes_core_admin_client": out(["rpm", "-q", "qubes-core-admin-client"]),
        "python3_qubesadmin": out(["rpm", "-q", "python3-qubesadmin"]),
        "qubes_running": int(out("qvm-ls --running --raw-list | wc -l")),
        "qubes_defined": int(out("qvm-ls --raw-list | wc -l")),
        "xen_domains": int(out("xl list | tail -n +2 | wc -l")),
        "block_devices": int(out("qvm-block ls | tail -n +2 | wc -l")),
        "pci_devices": int(out("qvm-pci ls | tail -n +2 | wc -l")),
    }

    idle_baselines = {}
    for key, cmd in [
        ("qvm_ls_default", ["qvm-ls"]),
        ("qvm_ls_raw", ["qvm-ls", "--raw-list"]),
        ("qvm_block_ls", ["qvm-block", "ls"]),
        ("qvm_pci_ls", ["qvm-pci", "ls"]),
    ]:
        run_timed(cmd)
        samples = [run_timed(cmd)["ms"] for _ in range(6)]
        idle_baselines[key] = {"samples_ms": samples, "stats": stats(samples)}

    s_default_fes = single_fes[: len(single_fes) // 2] if len(single_fes) >= 2 else single_fes
    s_raw_fes = single_fes[len(single_fes) // 2 :] if len(single_fes) >= 2 else single_fes
    mode2a_default = run_single_shot_phase(
        s_default_fes, a.block, ["qvm-ls"], a.cycles_per_front, a.delay, a.gap
    )
    mode2a_raw = run_single_shot_phase(
        s_raw_fes, a.block, ["qvm-ls", "--raw-list"], a.cycles_per_front, a.delay, a.gap
    )

    l_default_fes = loop_fes[: len(loop_fes) // 2] if len(loop_fes) >= 2 else loop_fes
    l_raw_fes = loop_fes[len(loop_fes) // 2 :] if len(loop_fes) >= 2 else loop_fes
    mode2b_default = run_loop_phase(
        l_default_fes, a.block, ["qvm-ls"], a.cycles_per_front, a.idle, a.gap
    )
    mode2b_raw = run_loop_phase(
        l_raw_fes, a.block, ["qvm-ls", "--raw-list"], a.cycles_per_front, a.idle, a.gap
    )

    def summarize_2a(recs):
        return {
            "attach_op": stats([r["op_ms"] for r in recs if r["op"] == "attach"]),
            "detach_op": stats([r["op_ms"] for r in recs if r["op"] == "detach"]),
            "ls_during_attach": stats([r["ls_ms"] for r in recs if r["op"] == "attach"]),
            "ls_during_detach": stats([r["ls_ms"] for r in recs if r["op"] == "detach"]),
            "attach_overlapped_count": sum(1 for r in recs if r["op"] == "attach" and r["overlapped"]),
            "detach_overlapped_count": sum(1 for r in recs if r["op"] == "detach" and r["overlapped"]),
        }

    def summarize_2b(data):
        ops = data["ops"]
        ls = data["ls_samples"]
        per_attach_peak = []
        per_detach_peak = []
        for o in ops:
            ovs = [s["ms"] for s in ls if overlap_ms(o["t0"], o["t1"], s["t0"], s["t1"]) > 0]
            if ovs:
                if o["op"] == "attach":
                    per_attach_peak.append(max(ovs))
                else:
                    per_detach_peak.append(max(ovs))
        return {
            "attach_op": stats([o["ms"] for o in ops if o["op"] == "attach"]),
            "detach_op": stats([o["ms"] for o in ops if o["op"] == "detach"]),
            "ls_idle": stats([s["ms"] for s in ls if s["tag"] == "idle"]),
            "ls_overlapping_attach": stats([s["ms"] for s in ls if s["tag"] == "attach"]),
            "ls_overlapping_detach": stats([s["ms"] for s in ls if s["tag"] == "detach"]),
            "ls_all_during_block": stats([s["ms"] for s in ls if s["tag"] in ("attach", "detach", "between", "both")]),
            "peak_ls_per_attach": stats(per_attach_peak),
            "peak_ls_per_detach": stats(per_detach_peak),
        }

    summary = {
        "idle_baselines": {k: v["stats"] for k, v in idle_baselines.items()},
        "mode2a_qvm_ls_default": summarize_2a(mode2a_default),
        "mode2a_qvm_ls_raw": summarize_2a(mode2a_raw),
        "mode2b_qvm_ls_default": summarize_2b(mode2b_default),
        "mode2b_qvm_ls_raw": summarize_2b(mode2b_raw),
    }

    out_obj = {
        "label": a.label,
        "env": env,
        "idle_baselines": idle_baselines,
        "mode2a_qvm_ls_default": mode2a_default,
        "mode2a_qvm_ls_raw": mode2a_raw,
        "mode2b_qvm_ls_default": mode2b_default,
        "mode2b_qvm_ls_raw": mode2b_raw,
        "summary": summary,
    }
    path = os.path.join(a.out, f"{a.label}.json")
    with open(path, "w") as f:
        json.dump(out_obj, f, indent=1)
    print(f"=== SUMMARY {a.label} ({env['qubes_core_dom0']} | {env['python3_qubesadmin']}) ===", flush=True)
    print(json.dumps(summary, indent=2), flush=True)


if __name__ == "__main__":
    main()
