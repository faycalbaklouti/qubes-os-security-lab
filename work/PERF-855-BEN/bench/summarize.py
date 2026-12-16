#!/usr/bin/python3
"""Print Markdown tables from the benchmark JSON files written by bench.py.

usage: summarize.py <results dir> --shipped LABEL[,LABEL...] --inproc ARM=LABEL[,LABEL...] [--inproc ...]
  --shipped: labels of shipped-package sessions, printed side by side
  --inproc:  a column title and the in-process run labels whose medians are shown (slash-separated)
"""
import argparse
import json
import os
import statistics


def load(d, label):
    p = os.path.join(d, f"{label}.json")
    return json.load(open(p)) if os.path.exists(p) else None


def fmt(s):
    return f"{s['median']:.0f} ({s['min']:.0f}-{s['max']:.0f})"


def shipped(d, labels):
    arms = [(l, load(d, l)) for l in labels]
    arms = [(l, r) for l, r in arms if r]
    if not arms:
        return ""
    out = ["| what | " + " | ".join(l for l, _ in arms) + " |"]
    out.append("|---|" + "---|" * len(arms))
    for key in ("qvm-block ls", "qvm-pci ls", "qvm-usb ls"):
        out.append(f"| `{key}` wall clock | " + " | ".join(fmt(r["tools"][key]) for _, r in arms) + " |")
    for key in ("admin.vm.device.block.Available", "admin.vm.device.block.Attached",
                "admin.vm.device.pci.Available", "admin.vm.device.pci.Attached", "admin.vm.device.usb.Available"):
        out.append(f"| `{key}`, sum of per-qube medians | " + " | ".join(f"{r['api'][key]['_sum_of_medians_ms']:.1f}" for _, r in arms) + " |")
    for key in ("qvm-block attach", "qvm-block detach"):
        out.append(f"| `{key}` | " + " | ".join(fmt(r["attach"][key]) for _, r in arms) + " |")
    out.append("| qubesd restart until the Admin API answers (3 runs) | " + " | ".join(fmt(r["restart"]) if "restart" in r else "-" for _, r in arms) + " |")
    out.append("")
    for l, r in arms:
        e = r["environment"]
        out.append(f"- {l}: {[p for p in e['packages'] if p.startswith('qubes-core-dom0')][0]}, "
                   f"{e['qubes_running']} running qubes of {e['qubes_defined']}, {len(e['block_devices'])} block devices listed, "
                   f"{e['pci_devices']} PCI devices, KSM run={e['ksm_run']}, at {e['time_utc']}")
    return "\n".join(out) + "\n"


def inproc(d, columns):
    arms = {}
    for title, labels in columns:
        runs = [load(d, l) for l in labels]
        runs = [r for r in runs if r]
        if runs:
            arms[title] = runs
    if not arms:
        return ""
    out = ["| path | " + " | ".join(arms) + " |"]
    out.append("|---|" + "---|" * len(arms))

    def cell(r, key, sub=None):
        m = r.get("micro", {}).get("qubesd code paths in-process", {})
        v = m.get(key)
        if v is not None and sub is not None:
            v = v.get(sub)
        return v

    rows = [
        ("block Available, backend with 6 devices", "block get_exposed_devices()+serialize() per backend qube (= Available)", "e2e-p855-back"),
        ("block Available, dom0 with 3 devices", "block get_exposed_devices()+serialize() per backend qube (= Available)", "dom0"),
        ("block Attached, one qube", "block get_attached_devices() per qube", "e2e-p855-f1"),
        ("get_device_attachments(backend), the pass run on every QubesDB change", "block get_device_attachments(backend) (runs on every QubesDB change and at load)", "e2e-p855-back"),
        ("pci Available, dom0 with 23 devices", "pci get_exposed_devices()+serialize() dom0 (= Available)", None),
        ("pci Attached, one qube", "pci get_attached_devices() per qube", "e2e-p855-f1"),
    ]
    for title, key, sub in rows:
        cells = []
        for runs in arms.values():
            vals = [cell(r, key, sub) for r in runs]
            vals = [v for v in vals if v]
            if not vals:
                cells.append("crashed before this step")
                continue
            cells.append(f"{'/'.join(f'{v['median']:.1f}' for v in vals)}; {vals[0]['xmldesc_calls_per_run']} / {vals[0]['libvirt_calls_per_run']}")
        out.append(f"| {title} | " + " | ".join(cells) + " |")
    cells = []
    for runs in arms.values():
        ls = [r["micro"]["qubesd code paths in-process"]["qubes.Qubes() load (fires domain-load for every qube)"] for r in runs]
        cells.append("/".join(f"{l['ms']:.0f}" for l in ls) + f"; {ls[0]['xmldesc_calls']} / {ls[0]['libvirt_calls']}")
    out.append("| `qubes.Qubes()` load, domain-load for every qube | " + " | ".join(cells) + " |")
    out.append("")
    r0 = next(iter(arms.values()))[0]
    mi = r0["micro"]
    xd = mi["libvirt XMLDesc per domain (100 calls)"]
    out.append(f"One `virDomain.XMLDesc()`: median over domains {statistics.median(v['median'] for v in xd.values()):.3f} ms "
               f"(XML {min(v['xml_bytes'] for v in xd.values())}-{max(v['xml_bytes'] for v in xd.values())} bytes); "
               f"lxml parse {statistics.median(v['median'] for v in mi['lxml fromstring per domain (100 parses)'].values()):.3f} ms; "
               f"xenstore /libxl vbd records of one qube {statistics.median(v['median'] for v in mi['xenstore /libxl vbd records per domain (100 calls)'].values()):.2f} ms, "
               f"of every domain {mi['xenstore /libxl vbd records of every domain (100 walks)']['median']:.1f} ms; "
               f"libvirt node device lookup+XMLDesc {statistics.median(v['median'] for v in mi['libvirt nodeDeviceLookupByName+XMLDesc (100 calls, first 5 devices)'].values()):.2f} ms. "
               f"Environment of the first run: {r0['environment']['qubes_running']} running qubes of {r0['environment']['qubes_defined']}, "
               f"{len(r0['environment']['block_devices'])} block devices.")
    return "\n".join(out) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("--shipped", default="")
    ap.add_argument("--inproc", action="append", default=[])
    args = ap.parse_args()
    if args.shipped:
        print(shipped(args.dir, args.shipped.split(",")))
    columns = []
    for spec in args.inproc:
        title, labels = spec.split("=", 1)
        columns.append((title, labels.split(",")))
    if columns:
        print(inproc(args.dir, columns))


if __name__ == "__main__":
    main()
