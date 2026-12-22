#!/usr/bin/python3
import glob
import json
import os
import statistics
import sys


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
    return max(0.0, (min(a1, b1) - max(a0, b0)) * 1000.0)


def main():
    d = sys.argv[1]
    arms = {}
    for f in sorted(glob.glob(os.path.join(d, "arm*-*.json"))):
        j = json.load(open(f))
        arm = j["label"].split("-")[0]
        a = arms.setdefault(arm, {
            "blocks": [],
            "env": j["env"],
            "idle": {"qvm_ls_default": [], "qvm_ls_raw": [], "qvm_block_ls": [], "qvm_pci_ls": []},
            "m2a_def": [],
            "m2a_raw": [],
            "m2b_def_ops": [],
            "m2b_def_ls": [],
            "m2b_def_peak_att": [],
            "m2b_def_peak_det": [],
            "m2b_raw_ops": [],
            "m2b_raw_ls": [],
            "m2b_raw_peak_att": [],
            "m2b_raw_peak_det": [],
        })
        a["blocks"].append(j["label"])
        for k in a["idle"]:
            a["idle"][k].extend(j["idle_baselines"][k]["samples_ms"])
        a["m2a_def"].extend(j["mode2a_qvm_ls_default"])
        a["m2a_raw"].extend(j["mode2a_qvm_ls_raw"])

        for key_in, ops_k, ls_k, pa_k, pd_k in [
            ("mode2b_qvm_ls_default", "m2b_def_ops", "m2b_def_ls", "m2b_def_peak_att", "m2b_def_peak_det"),
            ("mode2b_qvm_ls_raw", "m2b_raw_ops", "m2b_raw_ls", "m2b_raw_peak_att", "m2b_raw_peak_det"),
        ]:
            ops = j[key_in]["ops"]
            ls = j[key_in]["ls_samples"]
            a[ops_k].extend(ops)
            a[ls_k].extend(ls)
            for o in ops:
                ovs = [s["ms"] for s in ls if overlap_ms(o["t0"], o["t1"], s["t0"], s["t1"]) > 0]
                if ovs:
                    if o["op"] == "attach":
                        a[pa_k].append(max(ovs))
                    else:
                        a[pd_k].append(max(ovs))

    out = {}
    for arm, a in sorted(arms.items()):
        def sum2a(recs):
            return {
                "attach_op": stats([r["op_ms"] for r in recs if r["op"] == "attach"]),
                "detach_op": stats([r["op_ms"] for r in recs if r["op"] == "detach"]),
                "ls_during_attach": stats([r["ls_ms"] for r in recs if r["op"] == "attach"]),
                "ls_during_detach": stats([r["ls_ms"] for r in recs if r["op"] == "detach"]),
                "attach_overlapped": f"{sum(1 for r in recs if r['op'] == 'attach' and r['overlapped'])}/{sum(1 for r in recs if r['op'] == 'attach')}",
                "detach_overlapped": f"{sum(1 for r in recs if r['op'] == 'detach' and r['overlapped'])}/{sum(1 for r in recs if r['op'] == 'detach')}",
            }

        def sum2b(ops, ls, pa, pd):
            return {
                "attach_op": stats([o["ms"] for o in ops if o["op"] == "attach"]),
                "detach_op": stats([o["ms"] for o in ops if o["op"] == "detach"]),
                "ls_idle": stats([s["ms"] for s in ls if s["tag"] == "idle"]),
                "ls_overlap_attach": stats([s["ms"] for s in ls if s["tag"] == "attach"]),
                "ls_overlap_detach": stats([s["ms"] for s in ls if s["tag"] == "detach"]),
                "ls_all_block_phase": stats([s["ms"] for s in ls if s["tag"] in ("attach", "detach", "between", "both")]),
                "peak_ls_per_attach": stats(pa),
                "peak_ls_per_detach": stats(pd),
            }

        out[arm] = {
            "blocks": a["blocks"],
            "packages": {
                "qubes_core_dom0": a["env"]["qubes_core_dom0"],
                "qubes_core_admin_client": a["env"]["qubes_core_admin_client"],
                "python3_qubesadmin": a["env"]["python3_qubesadmin"],
            },
            "idle_baselines": {k: stats(v) for k, v in a["idle"].items()},
            "mode2a_qvm_ls_default": sum2a(a["m2a_def"]),
            "mode2a_qvm_ls_raw": sum2a(a["m2a_raw"]),
            "mode2b_qvm_ls_default": sum2b(a["m2b_def_ops"], a["m2b_def_ls"], a["m2b_def_peak_att"], a["m2b_def_peak_det"]),
            "mode2b_qvm_ls_raw": sum2b(a["m2b_raw_ops"], a["m2b_raw_ls"], a["m2b_raw_peak_att"], a["m2b_raw_peak_det"]),
        }

    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()
