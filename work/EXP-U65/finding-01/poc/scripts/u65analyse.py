#!/usr/bin/python3
"""usage: u65analyse.py RUN_DIR  (writes RUN_DIR/analysis.json and prints one summary line per trial)"""
import glob
import json
import os
import sys


def covered(order, frame_id):
    idx = [i for i, s in enumerate(order) if s["id"] == frame_id]
    if not idx:
        return None, []
    i = idx[0]
    p = order[i]
    cells = set()
    who = []
    for s in order[i + 1:]:
        x0, y0 = max(p["x"], s["x"]), max(p["y"], s["y"])
        x1, y1 = min(p["x"] + p["w"], s["x"] + s["w"]), min(p["y"] + p["h"], s["y"] + s["h"])
        if x0 < x1 and y0 < y1 and s.get("vm") not in (None, "dom0"):
            who.append((s.get("vm"), s["or"], s["w"], s["h"]))
            cells.update((x, y) for x in range(x0 - p["x"], x1 - p["x"], 4) for y in range(y0 - p["y"], y1 - p["y"], 4))
    total = len(range(0, p["w"], 4)) * len(range(0, p["h"], 4))
    return round(len(cells) / max(total, 1), 3), who


def analyse(d):
    ev = [json.loads(l) for l in open(os.path.join(d, "events.jsonl"))]
    t0 = ev[0]["t"]
    rel = lambda t: round(t - t0, 3)
    tr = json.load(open(os.path.join(d, "trial.json")))
    out = {"name": tr["name"], "bin": tr.get("bin", "u50att"), "att_args": tr["att"], "pre": tr.get("pre")}
    out["prompts"] = [{"n": e.get("n", 1), "t": rel(e["t"]), "user_time": e.get("user_time"), "state": e.get("net_wm_state")} for e in ev if e["kind"] == "prompt-mapped"]
    out["prompt_focus"] = [rel(e["t"]) for e in ev if e["kind"] == "active" and e.get("name") == "Operation execution"]
    out["plan_base"] = [(e.get("base"), rel(e["t_base"])) for e in ev if e["kind"] == "plan-base"]
    stacks = [(e["t"], e["order"]) for e in ev if e["kind"] == "stack"]
    keys = []
    for e in ev:
        if e["kind"] not in ("input-key", "input-click"):
            continue
        prior = [o for t, o in stacks if t <= e["t"]]
        cov = None
        if prior:
            frames = [s["id"] for s in prior[-1] if s.get("name") == "Operation execution"]
            if frames:
                cov = covered(prior[-1], frames[-1])
        what = e.get("key") or "click@%d,%d" % (e["x"], e["y"])
        keys.append({"t": rel(e["t"]), "input": what, "why": e["why"], "focus_name": e.get("focus_name"),
                     "focus_vm": e.get("focus_vm"), "prompt_covered": cov[0] if cov else None,
                     "covered_by": cov[1] if cov else None})
    out["inputs"] = keys
    att = []
    for l in open(os.path.join(d, "att.log")):
        p = l.split(None, 2)
        if len(p) == 3:
            att.append((rel(float(p[0])), p[2].strip()))
    out["att"] = [a for a in att if any(k in a[1] for k in ("cover mapped", "focus-out", "call started", "call exited", "no focus-out", "key win"))]
    out["decisions"] = [l.split("qrexec: ", 1)[1].strip() for l in open(os.path.join(d, "journal.txt")) if "qrexec:" in l and "qubes.Filecopy" in l and "untrusted" in l]
    out["vault"] = open(os.path.join(d, "vault.txt")).read().strip()
    res = json.load(open(os.path.join(d, "result.json")))
    out["leftover_prompts_closed_by_cleanup"] = res.get("leftover_prompts_closed")
    out["hooks"] = [h.get("out", "").strip()[-200:] for h in res.get("hooks", [])]
    return out


def main():
    root = sys.argv[1]
    rows = []
    for d in sorted(glob.glob(os.path.join(root, "*/"))):
        try:
            rows.append(analyse(d.rstrip("/")))
        except (OSError, ValueError, KeyError) as ex:
            rows.append({"name": d, "error": repr(ex)})
    json.dump(rows, open(os.path.join(root, "analysis.json"), "w"), indent=1)
    for r in rows:
        if "error" in r:
            print(r["name"], r["error"])
            continue
        print("%-40s prompts=%s focus=%s base=%s keys=%s decisions=%s vault=[%s] leftover=%s" % (
            r["name"], [(p["n"], p["t"], p["user_time"], [s.replace("_NET_WM_STATE_", "") for s in p["state"] or []]) for p in r["prompts"]],
            r["prompt_focus"], r["plan_base"],
            [(k["t"], k["input"], k["focus_vm"], k["focus_name"], k["prompt_covered"]) for k in r["inputs"]],
            [x[:90] for x in r["decisions"]], r["vault"].replace("\n", "; "), r["leftover_prompts_closed_by_cleanup"]))


if __name__ == "__main__":
    main()
