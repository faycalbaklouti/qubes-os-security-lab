#!/usr/bin/python3
"""Summarise run logs: what qube A saw of qube B's onion activity, and what B got."""
import collections
import json
import os
import sys

d = sys.argv[1]
DDG = "duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad"
NX = "am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid"
TPO = "2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid"
out = {}


def load(name):
    p = os.path.join(d, name)
    return json.load(open(p)) if os.path.exists(p) and os.path.getsize(p) else None


def count(events, addr):
    c = collections.Counter(e["action"] for e in events if e["address"] == addr)
    return dict(sorted(c.items()))


for tag in ("shipped-bisq", "stock-bisq", "fix-bisq", "reverted-bisq", "stock-share",
            "fix-share", "reverted-share", "fix-bisq-complain"):
    a, b = load(tag + ".A.json"), load(tag + ".B.json")
    if not a or not b:
        continue
    sid = b.get("service_id")
    r = {
        "A_total_HS_DESC_events": len(a["events"]),
        "A_events_about_B_onion": count(a["events"], sid),
        "A_events_about_B_HSFETCH_ddg": count(a["events"], DDG),
        "A_events_about_B_HSFETCH_nonexistent": count(a["events"], NX),
        "B_events_about_own_onion": count(b["events"], sid),
    }
    if "fetch" in b:
        r["B_own_UPLOADED_seen"] = b["own_uploaded"]
        r["B_events_about_own_HSFETCH_ddg"] = count(b["events"], DDG)
        r["B_events_about_own_HSFETCH_nonexistent"] = count(b["events"], NX)
        r["B_HSFETCH_result_events"] = b["fetch"]
    else:
        r["B_await_publication"] = "%s after %ss" % (b["await_publication"], b["seconds"])
    out[tag] = r

for tag in ("stock-defaults", "fix-defaults"):
    a = load(tag + ".A.json")
    if a:
        out[tag] = {"A_steps": [(s["cmd"], s["reply"].splitlines()[0]) for s in a["steps"]]}

for tag in ("stock-newnym", "fix-newnym"):
    a = load(tag + ".A.json")
    if not a:
        continue
    ready = a["t_ready"]
    out[tag] = {
        "A_steps": [(s["cmd"], s["reply"]) for s in a["steps"]],
        "A_own_HSFETCH_result": a["own_fetch_result"],
        "A_events_about_TPO_onion_B_visited_A_never_asked": count(a["events"], TPO),
        "A_events_about_ddg_after_NEWNYM_(B_visit)": collections.Counter(
            e["action"] for e in a["events"] if e["address"] == DDG and e["t"] > ready),
        "A_events_about_ddg_after_NEWNYM_raw": [e["raw"] for e in a["events"]
                                                 if e["address"] == DDG and e["t"] > ready],
    }
print(json.dumps(out, indent=1, default=dict))
