#!/usr/bin/env python3
"""Build the result tables of the re-run record from the run logs.

usage: make_tables.py <logs dir> <out dir>
Writes results.json (every run: decoded result, boot_id, KSM state) and
tables.md (the Markdown tables the README uses).
"""
import json
import pathlib
import re
import statistics
import subprocess
import sys

BOOTS = {
    "s0": "stock",
    "b1": "`spec-ctrl=eager-fpu=0`",
    "b2": "`cpufreq=hwp:verbose,hdc=no`",
    "b3": "`spec-ctrl=lock-harden`",
    "b4": "`spec-ctrl=eager-fpu=0`",
    "b5": "stock",
}
HERE = pathlib.Path(__file__).resolve().parent


def decode(logs, bases):
    if not bases:
        return []
    out = subprocess.run([sys.executable, str(HERE / "decode.py")] + [str(logs / b) for b in bases],
                         capture_output=True, text=True, check=True).stdout
    return json.loads(out)


def boot_meta(logs, tag):
    for f in sorted(logs.glob(f"{tag}-*.meta")):
        t = f.read_text(errors="replace")
        bid = re.search(r"boot_id=(\S+)", t)
        ksm = re.search(r"ksm_run=(\S+)", t)
        cl = re.search(r"xen_commandline\s*:\s*(.*)", t)
        return {"boot_id": bid.group(1) if bid else None, "ksm_run": ksm.group(1) if ksm else None,
                "xen_commandline": cl.group(1).strip() if cl else None}
    return None


def fhwp(logs, tag):
    res = {}
    for f in sorted(logs.glob(f"{tag}-f*.rx")):
        m = re.search(r"^SUMMARY payload_correct=(\d+)/(\d+) .* delta_mhz=([-\d.]+)", f.read_text(), re.M)
        if m:
            res[f.stem] = {"correct": int(m.group(1)), "nbits": int(m.group(2)), "delta_mhz": float(m.group(3))}
    return res


def overhead(logs, tag):
    res = {}
    for f in sorted(logs.glob(f"{tag}-cost-*.overhead")):
        t = f.read_text()
        d = {}
        for op, thr, ns in re.findall(r"^RUN (\w+) (\d+) \d+ ([\d.]+)$", t, re.M):
            d.setdefault(f"{op}_{thr}t", []).append(float(ns))
        d["qrexec_ms"] = [int(x) / 1000.0 for x in re.findall(r"^QREXEC .* ms=(\d+)e-3$", t, re.M)]
        d["bulk_mbs"] = [int(n) / int(ms) / 1000.0 for n, ms in re.findall(r"^BULK i=\d+ bytes=(\d+) ms=(\d+)$", t, re.M)]
        d["start_ms"] = [int(x) for x in re.findall(r"^START i=\d+ ms=(\d+)$", t, re.M)]
        res[f.stem.split("-cost-")[1]] = d
    share = logs / f"{tag}-share.share"
    if share.exists():
        res["share_blocks"] = [int(a) + int(b) for a, b in
                               re.findall(r"a=blocks=(\d+) b=blocks=(\d+)", share.read_text())]
    return res


def mmm(xs, fmt="{:.1f}"):
    if not xs:
        return "-"
    return f"{fmt.format(min(xs))} / {fmt.format(statistics.median(xs))} / {fmt.format(max(xs))}"


def main():
    logs, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    results = {}
    for tag in BOOTS:
        meta = boot_meta(logs, tag)
        if not meta:
            continue
        bases = sorted(p.name[:-5] for p in logs.glob(f"{tag}-*.meta")
                       if re.match(rf"{tag}-(xin-|d(stock|perf|des35|stock2|noturbo)-d|hwp(stock|perf|stock2)-freq)", p.name))
        results[tag] = {"setting": BOOTS[tag], **meta,
                        "runs": decode(logs, bases), "control_150ms": fhwp(logs, tag),
                        "overhead": overhead(logs, tag)}
    (out / "results.json").write_text(json.dumps(results, indent=1))

    md = ["## Boots", "", "| Boot | Extra Xen option | boot_id | KSM (dom0 `ksm/run`) |", "|---|---|---|---|"]
    for tag, r in results.items():
        md.append(f"| {tag} | {r['setting']} | `{r['boot_id']}` | {r['ksm_run']} |")

    md += ["", "## Lazy FPU: receiver and sender on one core", "",
           "| Boot | Run | Reads with AVX state in use | Decoded |", "|---|---|---|---|"]
    for tag, r in results.items():
        for x in r["runs"]:
            if x["kind"] != "xin":
                continue
            name = x["label"][len(tag) + 5:]
            share = f"{x['avx_reads']:,} of {x['reads']:,}"
            if x["avx_reads"] == 0:
                dec = "no signal"
            else:
                dec = f"{x['correct']}/{x['nbits']}"
                if "tp" in x:
                    dec += f" (false positives {x['fp']})"
            md.append(f"| {tag} | {name} | {share} | {dec} |")

    md += ["", "## Frequency: sender and receiver on separate cores (5 bit/s, 64-bit payload)", "",
           "| Boot | HWP setting | Receiver that sleeps between short reads: decoded (busy minus idle clock, MHz) | Receiver that averages 150 ms windows |",
           "|---|---|---|---|"]
    names = {"dstock": "stock (EPP 128)", "dperf": "`performance` preset", "ddes35": "`desired:35`",
             "dstock2": "stock again", "dnoturbo": "turbo off (EPP 128)"}
    fnames = {"dstock": "fstock", "dperf": "fperf", "ddes35": "fdes35", "dstock2": "fstock2"}
    for tag, r in results.items():
        groups = {}
        for x in r["runs"]:
            m = re.match(rf"{tag}-(d\w+?)-d", x["label"])
            if x["kind"] == "freq" and m:
                groups.setdefault(m.group(1), []).append(x)
        for g in ("dstock", "dperf", "ddes35", "dstock2", "dnoturbo"):
            if g not in groups:
                continue
            cells = ", ".join(f"{x['correct']}/64 ({x['payload_mean_1'] - x['payload_mean_0']:+.0f})" for x in groups[g])
            c = r["control_150ms"].get(f"{tag}-{fnames.get(g, '')}")
            ctl = f"{c['correct']}/64 ({c['delta_mhz']:+.1f})" if c else "not run"
            md.append(f"| {tag} | {names[g]} | {cells} | {ctl} |")

    md += ["", "## Cost (seven runs per hypercall loop: fastest / median / slowest)", "",
           "| Boot | HWP | `sched_yield` 1 thread, ns | `sched_yield` 4 threads, ns | `EVTCHNOP_status` 1 thread, ns | `EVTCHNOP_status` 4 threads, ns | `XENVER_version`, ns | qrexec call, ms (90) | 1 GiB over qrexec, MB/s (5) | qube start, ms (3) |",
           "|---|---|---|---|---|---|---|---|---|---|"]
    for tag, r in results.items():
        for mode in ("hwpstock", "hwpperf"):
            d = r["overhead"].get(mode)
            if not d:
                continue
            md.append(f"| {tag} | {'stock' if mode == 'hwpstock' else '`performance`'} | {mmm(d.get('yield_1t'))} | {mmm(d.get('yield_4t'))} | "
                      f"{mmm(d.get('evtchn_1t'))} | {mmm(d.get('evtchn_4t'))} | {mmm(d.get('xenver_1t'))} | "
                      f"{mmm(d['qrexec_ms'])} | {mmm(d['bulk_mbs'], '{:.0f}')} | {mmm(d['start_ms'], '{:.0f}')} |")
    md += ["", "| Boot | Two qubes running AVX2 on one core for 10 s: blocks done, per trial |", "|---|---|"]
    for tag, r in results.items():
        s = r["overhead"].get("share_blocks")
        if s:
            md.append(f"| {tag} | {', '.join(f'{x:,}' for x in s)} |")
    (out / "tables.md").write_text("\n".join(md) + "\n")
    print(f"wrote {out / 'results.json'} and {out / 'tables.md'}")


if __name__ == "__main__":
    main()
