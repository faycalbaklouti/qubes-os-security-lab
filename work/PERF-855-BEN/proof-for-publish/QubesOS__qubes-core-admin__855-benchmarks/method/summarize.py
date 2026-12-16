#!/usr/bin/python3
"""Print Markdown tables from the benchmark JSON files written by bench.py.

usage: summarize.py <results dir>
"""
import json
import os
import statistics
import sys


def load(d, label):
    p = os.path.join(d, f"{label}.json")
    return json.load(open(p)) if os.path.exists(p) else None


def fmt(s):
    return f"{s['median']:.1f} ({s['min']:.1f}-{s['max']:.1f})"


def shipped(d):
    arms = [(l, load(d, l)) for l in ("stock-a", "patched", "stock-b")]
    arms = [(l, r) for l, r in arms if r]
    if not arms:
        return ""
    out = ["## Shipped package, interleaved arms (median ms, min-max in brackets; 3 warm-up + 10 timed runs)\n"]
    out.append("| what | " + " | ".join(l for l, _ in arms) + " |")
    out.append("|---|" + "---|" * len(arms))
    for key in ("qvm-block ls", "qvm-pci ls", "qvm-usb ls"):
        out.append(f"| `{key}` wall clock | " + " | ".join(fmt(r["tools"][key]) for _, r in arms) + " |")
    for key in ("admin.vm.device.block.Available", "admin.vm.device.block.Attached",
                "admin.vm.device.pci.Available", "admin.vm.device.pci.Attached", "admin.vm.device.usb.Available"):
        out.append(f"| `{key}`, sum of per-qube medians | " + " | ".join(f"{r['api'][key]['_sum_of_medians_ms']:.1f}" for _, r in arms) + " |")
    for key in ("qvm-block attach", "qvm-block detach"):
        out.append(f"| `{key}` | " + " | ".join(fmt(r["attach"][key]) for _, r in arms) + " |")
    out.append("| qubesd restart until the Admin API answers (3 runs) | " + " | ".join(fmt(r["restart"]) if "restart" in r else "-" for _, r in arms) + " |")
    env = arms[0][1]["environment"]
    out.append("")
    out.append(f"Environment of these runs: {env['qubes_running']} running qubes of {env['qubes_defined']}, "
               f"{len(env['block_devices'])} block devices listed, {env['pci_devices']} PCI devices, KSM run={env['ksm_run']}, "
               f"packages: {', '.join(env['packages'])}; kernel {env['kernel']}, Xen {env['xen_version']}.")
    for l, r in arms:
        out.append(f"- {l}: qubes-core-dom0 {[p for p in r['environment']['packages'] if p.startswith('qubes-core-dom0')][0]}, "
                   f"{r['environment']['qubes_running']} running, {len(r['environment']['block_devices'])} block devices, at {r['environment']['time_utc']}")
    return "\n".join(out) + "\n"


def inproc(d):
    arms = {}
    for arm in ("main", "ben-rebased", "4933032b"):
        runs = [load(d, f"inproc-{arm}-pass{p}") for p in (1, 2)]
        runs = [r for r in runs if r]
        if runs:
            arms[arm] = runs
    if not arms:
        return ""
    names = {"main": "main", "ben-rebased": "#855 rebased on main", "4933032b": "prototype"}
    out = ["## In-process arms against the live libvirt (median ms per call; XMLDesc calls / libvirt calls per call; two interleaved passes)\n"]
    out.append("| path | " + " | ".join(names[a] for a in arms) + " |")
    out.append("|---|" + "---|" * len(arms))

    def cell(r, key, sub=None):
        m = r.get("micro", {}).get("qubesd code paths in-process", {})
        v = m.get(key)
        if v is None:
            return None
        if sub is not None:
            v = v.get(sub)
            if v is None:
                return None
        return v

    rows = [
        ("block Available, backend with 6 devices", "block get_exposed_devices()+serialize() per backend qube (= Available)", "e2e-p855-back"),
        ("block Available, dom0 with 3 devices", "block get_exposed_devices()+serialize() per backend qube (= Available)", "dom0"),
        ("block Attached, one qube (f1)", "block get_attached_devices() per qube", "e2e-p855-f1"),
        ("get_device_attachments(backend), per QubesDB change", "block get_device_attachments(backend) (runs on every QubesDB change and at load)", "e2e-p855-back"),
        ("pci Available, dom0 with 23 devices", "pci get_exposed_devices()+serialize() dom0 (= Available)", None),
        ("pci Attached, one qube (f1)", "pci get_attached_devices() per qube", "e2e-p855-f1"),
    ]
    for title, key, sub in rows:
        cells = []
        for a, runs in arms.items():
            vals = [cell(r, key, sub) for r in runs]
            vals = [v for v in vals if v]
            if not vals:
                cells.append("crashed" if a == "ben-rebased" else "-")
                continue
            meds = [v["median"] for v in vals]
            cells.append(f"{'/'.join(f'{m:.1f}' for m in meds)}; {vals[0]['xmldesc_calls_per_run']} / {vals[0]['libvirt_calls_per_run']}")
        out.append(f"| {title} | " + " | ".join(cells) + " |")
    cells = []
    for a, runs in arms.items():
        ls = [r["micro"]["qubesd code paths in-process"]["qubes.Qubes() load (fires domain-load for every qube)"] for r in runs]
        cells.append("/".join(f"{l['ms']:.0f}" for l in ls) + f"; {ls[0]['xmldesc_calls']} / {ls[0]['libvirt_calls']}")
    out.append("| `qubes.Qubes()` load (domain-load for every qube) | " + " | ".join(cells) + " |")
    out.append("")
    r0 = next(iter(arms.values()))[0]
    mi = r0["micro"]
    xd = mi["libvirt XMLDesc per domain (100 calls)"]
    out.append(f"One `virDomain.XMLDesc()`: median over domains {statistics.median(v['median'] for v in xd.values()):.3f} ms "
               f"(XML {min(v['xml_bytes'] for v in xd.values())}-{max(v['xml_bytes'] for v in xd.values())} bytes); "
               f"lxml parse {statistics.median(v['median'] for v in mi['lxml fromstring per domain (100 parses)'].values()):.3f} ms; "
               f"xenstore /libxl vbd records of one qube {statistics.median(v['median'] for v in mi['xenstore /libxl vbd records per domain (100 calls)'].values()):.2f} ms, "
               f"of every domain {mi['xenstore /libxl vbd records of every domain (100 walks)']['median']:.1f} ms; "
               f"libvirt node device lookup+XMLDesc {statistics.median(v['median'] for v in mi['libvirt nodeDeviceLookupByName+XMLDesc (100 calls, first 5 devices)'].values()):.2f} ms.")
    return "\n".join(out) + "\n"


def main():
    d = sys.argv[1]
    print(shipped(d))
    print(inproc(d))


if __name__ == "__main__":
    main()
