#!/usr/bin/env python3
import re
import subprocess
import sys
from pathlib import Path

LAB = Path(__file__).resolve().parent


def fpu_mode(meta_text):
    lines = [l for l in meta_text.splitlines() if "Support for" in l]
    if not lines:
        return "?"
    return "eager" if all("EAGER_FPU" in l for l in lines) else "lazy"


def qube_runs(logdir, tags):
    rows = []
    for tag in tags:
        bases = sorted(p.with_suffix("") for p in logdir.glob(f"{tag}-*xin-*.meta"))
        if not bases:
            continue
        out = subprocess.run([sys.executable, str(LAB / "decode.py"), "--lines", *map(str, bases)],
                             capture_output=True, text=True, check=True).stdout
        for line, base in zip(out.splitlines(), bases):
            meta = base.with_suffix(".meta").read_text(errors="replace")
            boot = re.search(r"boot_id=(\S+)", meta).group(1)
            virt = "hvm" if "-hvm-" in base.name else "pvh"
            decoded = re.search(r"decoded=(\S+)", line).group(1)
            reads = re.search(r"avx_reads=(\d+)/(\d+)", line)
            fp = re.search(r"false_positives=(\d+)", line)
            rows.append({"run": base.name, "boot": boot[:8], "fpu": fpu_mode(meta), "virt": virt,
                         "decoded": decoded, "avx_reads": int(reads.group(1)), "reads": int(reads.group(2)),
                         "fp": fp.group(1) if fp else ""})
    return rows


def raw_runs(probedir, tags):
    rows = []
    for tag in tags:
        meta = probedir / tag / "meta.txt"
        if not meta.exists():
            continue
        text = meta.read_text(errors="replace")
        boot = re.search(r"boot_id=(\S+)", text).group(1)
        for mode in ("pvh", "pv"):
            m = re.search(rf"rx-{mode}\.console:.*PROBE_RX_TOTAL reads=(\d+) avx_inuse_reads=(\d+) windows=(\d+) windows_ge1pct=(\d+)", text)
            if m:
                rows.append({"run": f"{tag} raw {mode}", "boot": boot[:8], "fpu": fpu_mode(text), "virt": mode,
                             "reads": int(m.group(1)), "avx_reads": int(m.group(2)),
                             "windows": f"{m.group(4)}/{m.group(3)}"})
    return rows


def main():
    logdir, probedir = Path(sys.argv[1]), Path(sys.argv[2])
    tags = sys.argv[3].split(",")
    print("| Run | Boot | Xen FPU switching | Qube type | Result | Reads with AVX state in use |")
    print("|---|---|---|---|---|---|")
    for r in qube_runs(logdir, tags):
        res = r["decoded"] if r["decoded"] == "no-signal" else (
            f"{r['decoded']} windows, {r['fp']} false positives" if r["fp"] else f"{r['decoded']} payload bits")
        print(f"| `{r['run']}` | `{r['boot']}` | {r['fpu']} | {r['virt'].upper()} | {res} | "
              f"{r['avx_reads']:,} of {r['reads']:,} ({100.0 * r['avx_reads'] / r['reads']:.1f}%) |")
    for r in raw_runs(probedir, [t + "-raw" for t in tags]):
        print(f"| `{r['run']}` | `{r['boot']}` | {r['fpu']} | raw {r['virt'].upper()} domain | "
              f"{r['windows']} windows of 100 ms with at least 1% | "
              f"{r['avx_reads']:,} of {r['reads']:,} ({100.0 * r['avx_reads'] / r['reads']:.1f}%) |")


if __name__ == "__main__":
    main()
