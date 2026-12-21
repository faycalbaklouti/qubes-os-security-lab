#!/usr/bin/python3
import json
import os
import sys


def overlap(a0, a1, b0, b1):
    return max(0.0, (min(a1, b1) - max(a0, b0)) * 1000.0)


def analyze_one(label, qpath, cpath):
    qevents = [json.loads(line) for line in open(qpath) if line.strip()]
    crecs = json.load(open(cpath))
    print(f"================ PROFILE {label} ================")
    for idx, r in enumerate(crecs):
        op = r["op"]
        op_r = r["op_res"]
        ls_r = r["ls_res"]
        w0 = min(op_r["t0"], ls_r["t0"]) - 0.05
        w1 = max(op_r["t1"], ls_r["t1"]) + 0.05
        print(
            f"\n[{idx}] op=qvm-block {op} ({op_r['ms']:.1f} ms) | "
            f"concurrent {' '.join(ls_r['cmd'])} ({ls_r['ms']:.1f} ms, "
            f"offset={(ls_r['t0']-op_r['t0'])*1000:.1f} ms)"
        )
        in_win = [e for e in qevents if overlap(w0, w1, e["t0"], e["t1"]) > 0]
        rpcs = [e for e in in_win if e["kind"] == "rpc"]
        libv = [e for e in in_win if e["kind"] == "libvirt"]
        bext = [e for e in in_win if e["kind"] == "block_ext"]
        stalls = [e for e in in_win if e["kind"] == "loop_stall"]

        xmldesc_calls = [e for e in libv if e["fn"] == "XMLDesc"]
        attach_calls = [e for e in libv if e["fn"] == "attachDevice"]
        detach_calls = [e for e in libv if e["fn"] == "detachDevice"]

        print(
            f"  libvirt summary: XMLDesc n={len(xmldesc_calls)} sum={sum(e['ms'] for e in xmldesc_calls):.1f} ms | "
            f"attachDevice n={len(attach_calls)} sum={sum(e['ms'] for e in attach_calls):.1f} ms | "
            f"detachDevice n={len(detach_calls)} sum={sum(e['ms'] for e in detach_calls):.1f} ms"
        )
        for e in bext:
            print(
                f"  block_ext {e['fn']:30s} +{(e['t0']-op_r['t0'])*1000:7.1f} ms  dur={e['ms']:7.1f} ms"
            )
        for e in attach_calls + detach_calls:
            print(
                f"  libvirt   {e['fn']:30s} +{(e['t0']-op_r['t0'])*1000:7.1f} ms  dur={e['ms']:7.1f} ms  vm={e['vm']}"
            )
        for e in stalls:
            print(
                f"  LOOP_STALL                               +{(e['t0']-op_r['t0'])*1000:7.1f} ms  stall={e['stall_ms']:7.1f} ms"
            )
        print("  RPCs in window (wall >= 5ms or vm.List/device.*):")
        for e in rpcs:
            if e["wall_ms"] >= 5.0 or "List" in e["method"] or "device." in e["method"] or "CurrentState" in e["method"]:
                print(
                    f"    +{(e['t0']-op_r['t0'])*1000:7.1f} ms  wall={e['wall_ms']:7.1f} ms  cpu={e['cpu_ms']:6.1f} ms  "
                    f"{e['method']} dest={e['dest']} arg={e['arg']}"
                )


def main():
    d = sys.argv[1]
    for label in ("armA-main", "armB-1047", "armD-full"):
        qp = os.path.join(d, f"qubesd-{label}.jsonl")
        cp = os.path.join(d, f"client-{label}.json")
        if os.path.exists(qp) and os.path.exists(cp):
            analyze_one(label, qp, cp)


if __name__ == "__main__":
    main()
