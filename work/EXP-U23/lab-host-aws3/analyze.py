#!/usr/bin/python3
"""Summarize EXP-U23 property-test call logs: for each source, which (method, target class) combinations
were allowed, every response that named a qube outside the source's scope (grouped by method and
argument), hard invariant violations, and call counts by outcome."""
import collections
import json
import sys
import xml.etree.ElementTree as ET

SCOPE_TAG = {"sys-audio": "audiovm-sys-audio", "sys-gui": "guivm-sys-gui",
             "e2e-u23-rmgmt": "backup-restore-in-progress"}
SELF = {"sys-audio": True, "sys-gui": True, "e2e-u23-rmgmt": False}

root = ET.parse("/var/lib/qubes/qubes.xml").getroot()
TAGS, UUIDS = {}, {}
for d in root.find("domains"):
    props = {p.get("name"): (p.text or "") for p in d.findall("properties/property")}
    name = props.get("name") or ("dom0" if d.get("class") == "AdminVM" else d.get("id"))
    TAGS[name] = {t.get("name") for t in d.findall("tags/tag")}
    UUIDS[props.get("uuid", "").lower()] = name


def tclass(src, t):
    name = t
    if t.startswith("uuid:"):
        if t[5:] == "00000000-0000-0000-0000-000000000000":
            return "uuid:dom0"
        name = UUIDS.get(t[5:].lower())
        if name is None:
            return "uuid:unknown"
        pre = "uuid:"
    else:
        pre = ""
    if name in ("dom0", "@adminvm"):
        return pre + "dom0"
    if name == src and SELF[src]:
        return pre + "self"
    if name in TAGS:
        return pre + ("in-scope" if SCOPE_TAG[src] in TAGS[name] else "out-of-scope")
    if t.startswith("@"):
        return "keyword:" + t.split(":")[0]
    return "other"


ONLY = None
args = sys.argv[1:]
if args and args[0].startswith("--src="):
    ONLY = args.pop(0).split("=", 1)[1]
out = {}
for path in args:
    for line in open(path):
        r = json.loads(line)
        if "m" not in r or r.get("cls") == "skipped-unsafe":
            continue
        src = r["src"]
        if ONLY and src != ONLY:
            continue
        s = out.setdefault(src, {"calls": 0, "by_phase": collections.Counter(), "cls": collections.Counter(),
                                 "allowed": collections.Counter(), "violations": [], "exposure": collections.Counter(),
                                 "exposure_examples": {}, "power": [], "qubesd_refused": collections.Counter()})
        s["calls"] += 1
        s["by_phase"][r.get("phase")] += 1
        s["cls"][r["cls"]] += 1
        tc = tclass(src, r["t"])
        if r["cls"] != "denied":
            s["allowed"]["%s -> %s" % (r["m"], tc)] += 1
        if r["cls"] == "qubesd-refused":
            s["qubesd_refused"]["%s -> %s" % (r["m"], tc)] += 1
        if r.get("viol"):
            s["violations"].append({k: r.get(k) for k in ("phase", "m", "t", "a", "cls", "viol", "diff")})
        if r.get("power"):
            s["power"].append({k: r.get(k) for k in ("phase", "m", "t", "a", "cls", "power")})
        names = sorted(set(r.get("exp_names") or []) | set(r.get("exp_uuids") or []))
        if names:
            key = "%s+%s -> %s" % (r["m"], r.get("a", ""), tc)
            s["exposure"][key] += 1
            s["exposure_examples"].setdefault(key, sorted(names)[:8])
for src, s in out.items():
    print("=" * 100)
    print(src, "calls", s["calls"], dict(s["by_phase"]))
    print("outcomes", dict(s["cls"]))
    print("hard invariant violations:", len(s["violations"]))
    for v in s["violations"][:10]:
        print("  VIOLATION", json.dumps(v)[:1500])
    print("out-of-scope power changes:", len(s["power"]))
    for p in s["power"][:10]:
        print("  POWER", json.dumps(p)[:400])
    print("-- allowed (method -> target class): count")
    for k, n in sorted(s["allowed"].items()):
        print("  ", k, n)
    print("-- responses naming out-of-scope qubes (method+arg -> target class): count, example names")
    for k, n in sorted(s["exposure"].items()):
        print("  ", k, n, s["exposure_examples"][k])
