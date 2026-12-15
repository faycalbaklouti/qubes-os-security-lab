#!/usr/bin/python3
"""EXP-U23: pull specific edge cases out of the call logs for covered-clean.md."""
import collections, json, sys
D = sys.argv[1]
rows = []
for f in ("calls-full.jsonl", "calls-full2-audio.jsonl", "calls-full2-gui.jsonl", "calls-full2-rmgmt.jsonl"):
    for line in open(f"{D}/{f}"):
        r = json.loads(line)
        if "m" in r and r.get("cls") != "skipped-unsafe":
            if f == "calls-full.jsonl" and r["src"] == "sys-gui":
                continue  # superseded first pass
            rows.append(r)
def show(title, pred, limit=12):
    c = collections.Counter()
    for r in rows:
        if pred(r):
            c[(r["src"], r["m"], r["t"][:48], r.get("a", "")[:40], r["cls"])] += 1
    print("##", title, sum(c.values()))
    for k, n in sorted(c.items())[:limit]:
        print("  ", n, *k)
show("uppercase uuid targets", lambda r: r["t"].startswith("uuid:") and r["t"] != r["t"].lower())
show("tag.Set/Remove of protected or privilege tags by a non-dom0 source (not policy-refused)",
     lambda r: r["m"] in ("admin.vm.tag.Set", "admin.vm.tag.Remove") and r["cls"] != "denied" and
     r.get("a", "").startswith(("created-by-", "backup-restore-", "guivm-", "audiovm-", "disp-created-by-", "anon-", "whonix-")), 40)
show("feature.Set/Remove of prohibited features (not policy-refused)",
     lambda r: r["m"] in ("admin.vm.feature.Set", "admin.vm.feature.Remove") and r["cls"] != "denied" and
     r.get("a", "") in ("preload-dispvm", "preload-dispvm-completed", "deferred-netvm-original", "preload-dispvm-in-progress"), 20)
show("sys-gui admin.vm.Create*/CreateDisposable/Remove (any outcome)",
     lambda r: r["src"] == "sys-gui" and (r["m"].startswith("admin.vm.Create") or r["m"] == "admin.vm.Remove"), 6)
show("sys-gui calls with outcome other than denied on out-of-scope or dom0 targets for write methods",
     lambda r: r["src"] == "sys-gui" and r["cls"] != "denied" and any(x in r["m"] for x in (".Set", ".Remove", ".Reset", ".Create", ".Add", ".Clone", ".Import", ".Start", ".Kill", ".Shutdown", ".Assign", ".Attach")) and
     r["t"] in ("dom0", "@adminvm", "vault", "e2e-u23-out1", "e2e-u23-out-dvm", "fedora-44-xfce", "sys-firewall"), 20)
show("CloneTo with a token (any source)", lambda r: r["m"] == "admin.vm.volume.CloneTo" and r["cls"] != "denied", 10)
show("policy.* services not refused by policy", lambda r: r["m"].startswith("policy.") and r["cls"] != "denied", 10)
