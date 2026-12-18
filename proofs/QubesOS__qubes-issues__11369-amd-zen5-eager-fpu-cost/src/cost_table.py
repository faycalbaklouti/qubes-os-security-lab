#!/usr/bin/env python3
import json
import sys

ROWS = [
    ("pingpong_same-pcpu_ondemand_mean_us", "qube-to-qube qrexec ping-pong, both vCPUs on one pCPU, mean round trip", "us", "ondemand"),
    ("pingpong_same-pcpu_ondemand_p99_us", "same, 99th percentile of the 20,000 round trips of a run", "us", "ondemand"),
    ("pingpong_unpinned_ondemand_mean_us", "qube-to-qube qrexec ping-pong, unpinned, mean round trip", "us", "ondemand"),
    ("pingpong_same-pcpu_performance_mean_us", "ping-pong on one pCPU, mean round trip", "us", "performance"),
    ("pingpong_unpinned_performance_mean_us", "ping-pong unpinned, mean round trip", "us", "performance"),
    ("qrexec_dom0_to_qube_true_ms", "qrexec call from dom0 (`qvm-run -p qube true`)", "ms", "ondemand"),
    ("qrexec_1GiB_qube_to_dom0_MBps", "1 GiB from a qube to dom0 over qrexec", "MB/s", "ondemand"),
    ("qube_start_ms", "qube start (`qvm-start`, PVH)", "ms", "ondemand"),
    ("hcall_yield_1t_ns", "dom0 `SCHEDOP_yield` hypercall, 1 thread", "ns", "ondemand"),
    ("hcall_evtchn_1t_ns", "dom0 `EVTCHNOP_status` hypercall, 1 thread", "ns", "ondemand"),
    ("fpu_alone_ondemand_a_Mblocks", "AVX2 loop alone on its pCPU, blocks in 10 s", "M", "ondemand"),
    ("fpu_alone512_ondemand_a_Mblocks", "AVX-512 loop alone on its pCPU, blocks in 10 s", "M", "ondemand"),
    ("fpu_share_ondemand_sum_Mblocks", "two AVX2 loops sharing one pCPU, blocks of both in 10 s", "M", "ondemand"),
    ("fpu_share512_ondemand_sum_Mblocks", "two AVX-512 loops sharing one pCPU, blocks of both in 10 s", "M", "ondemand"),
    ("fpu_share512_performance_sum_Mblocks", "two AVX-512 loops sharing one pCPU, blocks of both in 10 s", "M", "performance"),
    ("fpu_wake512_ondemand_a_Mblocks", "AVX-512 loop next to a qube that sleeps 20 us in a loop, blocks in 10 s", "M", "ondemand"),
    ("fpu_wake512_ondemand_wakeups_k", "same, wakeups of the sleeping qube in 10 s", "k", "ondemand"),
    ("fpu_wake512_performance_a_Mblocks", "AVX-512 loop next to a qube that sleeps 20 us in a loop, blocks in 10 s", "M", "performance"),
    ("fpu_wake512_performance_wakeups_k", "same, wakeups of the sleeping qube in 10 s", "k", "performance"),
]


def fmt(x):
    if abs(x) >= 1000:
        return f"{x:,.0f}"
    if abs(x) >= 100:
        return f"{x:.1f}"
    return f"{x:.3g}" if abs(x) < 10 else f"{x:.2f}"


def main():
    data = json.load(open(sys.argv[1]))
    lazy, eager = data["lazy_boots"], data["eager_boots"]
    print("| Workload | Governor | Unit | Lazy boots: mean per boot | Eager boots: mean per boot | Eager minus lazy, boot means, 95% interval | Eager minus lazy, all runs pooled, 95% interval |")
    print("|---|---|---|---|---|---|---|")
    for key, label, unit, gov in ROWS:
        m = data["metrics"].get(key)
        if not m or "eager_minus_lazy_runs" not in m:
            continue
        pb = m["per_boot"]
        lz = ", ".join(f"{fmt(pb[t]['mean'])}" for t in lazy if t in pb)
        eg = ", ".join(f"{fmt(pb[t]['mean'])}" for t in eager if t in pb)
        d = m["eager_minus_lazy_runs"]
        bb = m.get("between_boots")
        bcol = (f"{fmt(bb['diff_b_minus_a'])} ({bb['rel_pct']:+.2f}%), {fmt(bb['ci95_low'])} to {fmt(bb['ci95_high'])}"
                if bb else "needs two boots per arm")
        print(f"| {label} | {gov} | {unit} | {lz} | {eg} | {bcol} | {fmt(d['diff_b_minus_a'])} "
              f"({d['rel_pct']:+.2f}%), {fmt(d['ci95_low'])} to {fmt(d['ci95_high'])} |")


if __name__ == "__main__":
    main()
