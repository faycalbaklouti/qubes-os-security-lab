#!/usr/bin/env python3
import json, re
W = "/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214"
res = {r["job"]: r for r in json.load(open(W + "/logs/tests.json"))}
def fails(job):
    txt = open("%s/logs/tests/%s.log" % (W, job), errors="replace").read()
    return set(re.findall(r"^(?:FAILED|ERROR) (\S+)", txt, re.M))
b, t = fails("base"), fails("tip")
print("base failed=%d tip failed=%d identical=%s only_base=%s only_tip=%s" % (len(b), len(t), b == t, sorted(b - t), sorted(t - b)))
import collections
print("tip failures by class:", dict(collections.Counter(x.split("::")[1] for x in t)))
out = []
for job in sorted(res):
    m = re.match(r"pr(\d+)-head", job)
    if not m:
        continue
    n = m.group(1)
    h, mg = fails(job), fails("pr%s-merged" % n)
    out.append((int(n), len(h), len(mg), h == mg, sorted(mg - h), res[job]["summary"], res["pr%s-merged" % n]["summary"]))
for o in sorted(out):
    print("pr%d head_failed=%d merged_failed=%d identical=%s new_in_merged=%s | head: %s | merged: %s" % o)
# pre-existing failure causes in this container
txt = open(W + "/logs/tests/tip.log", errors="replace").read()
for pat in ("test_460_vm_device_available", "test_100_varlibqubes_btrfs_accessible"):
    i = txt.find("_ " + pat) if ("_ " + pat) in txt else txt.find(pat + " _")
    print("---- first traceback for", pat)
    j = txt.find(pat)
    seg = txt[txt.find("____", max(0, txt.find("= FAILURES =")) ):][:0]
    k = txt.find("TC_00_VMs." + pat) if "TC_00_VMs." + pat in txt else txt.find("." + pat + " ")
    print(txt[k - 200:k + 1800] if k > 0 else "(not found)")
