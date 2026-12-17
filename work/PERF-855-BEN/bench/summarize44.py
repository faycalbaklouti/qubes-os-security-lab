#!/usr/bin/python3
"""Summarise the R4.4 benchmark sessions (bench44.py JSON) of PERF-855-BEN.

usage: summarize44.py <results-dir> [label ...]
Prints, per arm: tool medians (min-max) over the timed runs, Admin API medians for the device calls, in-process
libvirt call counts, qubesd restart; then the before/after table of the given arms pooled per arm kind.
Arm kinds by label: stock-* (Qubes build of main), final-* (this PR, final tree d6eadb98), pr-* (an earlier
revision of this PR, tree f549f1bb), mainbuilt (our build of main).
"""
import json
import os
import statistics
import sys

d = sys.argv[1]
labels = sys.argv[2:] or ["stock-a", "pr-a", "mainbuilt", "stock-b", "pr-b", "stock-c", "final-a", "stock-d", "final-b"]
res = {}
for lab in labels:
    p = os.path.join(d, lab + ".json")
    if os.path.exists(p):
        res[lab] = json.load(open(p))


def fmt(s):
    return "%.0f ms (%.0f-%.0f)" % (s["median"], s["min"], s["max"])


for lab, r in res.items():
    env = r["environment"]
    print("== %s: %s; %s running qubes (%s); %s block, %s usb, %s pci devices; boot_id %s" % (
        lab, ", ".join(p for p in env["packages"] if "core-dom0" in p), env["qubes_running"],
        " ".join(env["running_names"]), len(env["block_devices"]), env["usb_devices"], env["pci_devices"],
        env["boot_id"]))
    for name, t in r.get("tools", {}).items():
        print("  %-14s %s  exit=%s lines=%s n=%s" % (name, fmt(t), t["exit_first"], t["lines_first"], t["n"]))
    api = r.get("api", {})
    for m in ("admin.vm.device.block.Available", "admin.vm.device.pci.Available", "admin.vm.device.pci.Attached",
              "admin.vm.device.block.Attached", "admin.vm.device.usb.Available"):
        if m in api:
            per = {k: v for k, v in api[m].items() if not k.startswith("_")}
            top = max(per.items(), key=lambda kv: kv[1]["median"])
            print("  %-34s sum of medians %.1f ms over %d qubes; largest %s %s" % (
                m, api[m]["_sum_of_medians_ms"], len(per), top[0], fmt(top[1])))
    ip = r.get("micro", {}).get("qubesd code paths in-process", {})
    if ip:
        load = ip["qubes.Qubes() load (fires domain-load for every qube)"]
        print("  in-process Qubes() load: %s ms, %s XMLDesc, %s libvirt calls" % (
            load["ms"], load["xmldesc_calls"], load["libvirt_calls"]))
        first = ip.get("pci Available dom0, first listing of a fresh app")
        if first:
            print("  in-process pci Available dom0 first listing: %s ms, %s libvirt calls %s" % (
                first["ms"], first["libvirt_calls"], first["libvirt_calls_by_name"]))
        pa = ip.get("pci get_exposed_devices()+serialize() dom0 (= Available)")
        if pa:
            print("  in-process pci Available dom0 repeated: %s median, %s libvirt calls" % (
                pa["median"], pa["libvirt_calls_per_run"]))
        for k, v in ip.get("block get_exposed_devices()+serialize() per backend qube (= Available)", {}).items():
            print("  in-process block Available %s (%s devices): %s ms median, %s XMLDesc, %s libvirt calls" % (
                k, v["devices"], v["median"], v["xmldesc_calls_per_run"], v["libvirt_calls_per_run"]))
        att = ip.get("pci get_attached_devices() per qube", {})
        if att:
            print("  in-process pci Attached, all running qubes: %.2f ms (sum of medians), %d XMLDesc per round" % (
                sum(v["median"] for v in att.values()), sum(v["xmldesc_calls_per_run"] for v in att.values())))
    if "restart" in r:
        print("  qubesd restart until the Admin API answers: %s" % fmt(r["restart"]))

print()
print("== pooled: median of all timed runs of the arms of a kind, min-max over them")
kinds = {"stock (main)": [l for l in res if l.startswith("stock")], "this PR": [l for l in res if l.startswith("final")],
         "earlier revision": [l for l in res if l.startswith("pr")],
         "our build of main": [l for l in res if l == "mainbuilt"]}
for name in ("qvm-pci ls", "qvm-block ls", "qvm-usb ls"):
    row = []
    for kind, labs in kinds.items():
        samples = [x for l in labs for x in res[l].get("tools", {}).get(name, {}).get("samples_ms", [])]
        if samples:
            row.append("%s: %.0f ms (%.0f-%.0f, n=%d)" % (kind, statistics.median(samples), min(samples), max(samples), len(samples)))
    print("  %-13s %s" % (name, " | ".join(row)))
row = []
for kind, labs in kinds.items():
    samples = [x for l in labs for x in res[l].get("restart", {}).get("samples_ms", [])]
    if samples:
        row.append("%s: %.0f ms (%.0f-%.0f, n=%d)" % (kind, statistics.median(samples), min(samples), max(samples), len(samples)))
print("  %-13s %s" % ("qubesd restart", " | ".join(row)))
