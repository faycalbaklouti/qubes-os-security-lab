#!/usr/bin/python3
"""Pool the Admin API samples and in-process figures of the run44b sessions per arm (PERF-855-BEN proof).

usage: pool44.py <results-dir>
"""
import json
import os
import statistics
import sys

d = sys.argv[1]
arms = {"stock (main)": ["stock-c", "stock-d"], "this PR": ["final-a", "final-b"]}
res = {lab: json.load(open(os.path.join(d, lab + ".json"))) for labs in arms.values() for lab in labs}


def pooled(samples):
    return "%.1f ms (%.1f-%.1f, n=%d)" % (statistics.median(samples), min(samples), max(samples), len(samples))


calls = [("admin.vm.device.block.Available", "sys-usb"), ("admin.vm.device.pci.Available", "dom0"),
         ("admin.vm.device.block.Attached", "e2e-p855-f1"), ("admin.vm.device.usb.Available", "sys-usb")]
for method, vm in calls:
    print("%-34s %-12s %s" % (method, vm, " | ".join(
        "%s: %s" % (arm, pooled([x for lab in labs for x in res[lab]["api"][method][vm]["samples_ms"]]))
        for arm, labs in arms.items())))
for arm, labs in arms.items():
    per_round = [sum(res[lab]["api"]["admin.vm.device.pci.Attached"][vm]["samples_ms"][i]
                     for vm in res[lab]["api"]["admin.vm.device.pci.Attached"] if not vm.startswith("_"))
                 for lab in labs for i in range(20)]
    print("admin.vm.device.pci.Attached, all 8 running qubes, %s: %s" % (arm, pooled(per_round)))
key = "block get_device_attachments(backend) (runs on every QubesDB change and at load)"
for arm, labs in arms.items():
    for lab in labs:
        v = res[lab]["micro"]["qubesd code paths in-process"][key]["sys-usb"]
        print("in-process get_device_attachments(sys-usb) %s %s: %s ms median (%s-%s), %s XMLDesc" % (
            arm, lab, v["median"], v["min"], v["max"], v["xmldesc_calls_per_run"]))
for arm, labs in arms.items():
    for lab in labs:
        env = res[lab]["environment"]
        print("%s %s: ksm_run=%s, %s, xen %s, kernel %s, nproc %s, %s" % (arm, lab, env["ksm_run"], env["qubes_release"],
              env["xen_version"], env["kernel"], env["nproc"], env["memory_mb"]))
print(" ".join(res["final-a"]["environment"]["packages"]))
