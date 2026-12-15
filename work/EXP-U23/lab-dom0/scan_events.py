#!/usr/bin/python3
"""Parse the admin.Events / admin.vm.Stats streams captured by events_probe.sh and report, per source and
stream, every event about a qube outside the source's scope and any occurrence of the secret marker."""
import glob
import json
import os
import xml.etree.ElementTree as ET

D = "/root/completion-20261212/EXP-U23"
SEC = open(D + "/secret.txt").read().strip().encode()
SCOPE_TAG = {"sys-audio": "audiovm-sys-audio", "sys-gui": "guivm-sys-gui"}


def domains():
    root = ET.parse("/var/lib/qubes/qubes.xml").getroot()
    out = {}
    for d in root.find("domains"):
        props = {p.get("name"): (p.text or "") for p in d.findall("properties/property")}
        name = props.get("name") or ("dom0" if d.get("class") == "AdminVM" else d.get("id"))
        out[name] = {t.get("name") for t in d.findall("tags/tag")}
    return out


def parse(buf):
    evs, i = [], 0
    while i < len(buf):
        if buf[i:i + 2] != b"1\x00":
            j = buf.find(b"1\x00", i + 1)
            if j < 0:
                break
            i = j
            continue
        i += 2
        j = buf.find(b"\x00", i)
        if j < 0:
            break
        subj = buf[i:j]
        i = j + 1
        j = buf.find(b"\x00", i)
        if j < 0:
            break
        ev = buf[i:j]
        i = j + 1
        kw = []
        while True:
            j = buf.find(b"\x00", i)
            if j < 0:
                i = len(buf)
                break
            k = buf[i:j]
            i = j + 1
            if k == b"":
                break
            j = buf.find(b"\x00", i)
            if j < 0:
                j = len(buf)
            kw.append((k.decode(errors="replace"), buf[i:j].decode(errors="replace")))
            i = j + 1
        evs.append((subj.decode(errors="replace"), ev.decode(errors="replace"), kw))
    return evs


doms = domains()
report = {}
for path in sorted(glob.glob(D + "/events-*-ev-*.bin")):
    base = os.path.basename(path)[len("events-"):-len(".bin")]
    src, stream = base.split("-ev-")
    scope = {n for n, tags in doms.items() if SCOPE_TAG[src] in tags} | {src}
    outside = {n for n in doms if n not in scope and n != "dom0"}
    buf = open(path, "rb").read()
    evs = parse(buf)
    with open(path[:-4] + ".txt", "w") as f:
        for s, e, kw in evs:
            f.write("%s %s %s\n" % (s or "(app)", e, " ".join("%s=%s" % kv for kv in kw)))
    hits = []
    for s, e, kw in evs:
        named = sorted({s} & outside | {v for _, v in kw if v in outside})
        if named:
            hits.append({"subject": s or "(app)", "event": e, "outside_qubes": named,
                         "kwargs": dict(kw)})
    kinds = {}
    for h in hits:
        key = "%s %s" % (h["subject"], h["event"])
        kinds[key] = kinds.get(key, 0) + 1
    report["%s %s" % (src, stream)] = {
        "bytes": len(buf), "events": len(evs), "secret_marker_present": SEC in buf,
        "events_naming_outside_qubes": len(hits), "kinds": kinds,
        "subjects": sorted({s or "(app)" for s, _, _ in evs}),
        "examples": hits[:12]}
print(json.dumps(report, indent=1, sort_keys=True))
