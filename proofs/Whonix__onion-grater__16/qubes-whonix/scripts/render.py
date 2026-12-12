#!/usr/bin/python3
"""Render lane D4 run logs into plain verbatim traces (one file per case) for the proof and PR body."""
import json
import os
import sys

d = sys.argv[1]
os.makedirs(os.path.join(d, "traces"), exist_ok=True)
H = "10.137.0.5"
DDG = "duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad"
NX = "am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid"
TPO = "2gzyxa5ihm7nsggfxnu52rck2vv4rvmdlkiu3zzui5du4xyclen53wid"
LABEL = {"shipped": "onion-grater 3:14.4-1 as shipped in the whonix-gateway-18 template 4.3.0-202611100908",
         "pr16": "PR #16 head 9a658c5451b4",
         "fixed": "PR #16 head + HS_DESC fix (sha256 cc7588b1...)"}


def read(name):
    p = os.path.join(d, name)
    return open(p).read().rstrip("\n") if os.path.exists(p) else ""


def events(evs, short=None):
    lines = []
    for e in evs:
        raw = "650 " + e["raw"]
        lines.append("%8.3fs  %s" % (e["t"], raw if short is None else raw[:short]))
    return "\n".join(lines) if lines else "(none)"


def case(tag, v, prof, mode="normal"):
    a = json.load(open(os.path.join(d, tag + ".A.json")))
    b = json.load(open(os.path.join(d, tag + ".B.json")))
    out = ["# %s: gateway runs %s, profile 40_%s%s" % (tag, LABEL[v], prof,
                                                       ", --complain" if mode == "complain" else "")]
    out.append("\n## workstation B, qube e2e-d4qw-wsb (10.137.0.7)")
    if prof == "bisq":
        out.append("$ python3 og_client.py bisq %s B.json %s %s" % (H, DDG, NX))
    else:
        out.append("$ python3 og_client.py share %s B.json   # stem create_ephemeral_hidden_service(..., await_publication=True), as OnionShare does" % H)
    out.append(read(tag + ".B.out"))
    sid = b.get("service_id")
    out.append("\nHS_DESC events B received (address = B's onion %s or B's HSFETCH targets):" % sid)
    out.append(events(b["events"]))
    out.append("\n## workstation A, qube e2e-d4qw-wsa (10.137.0.6), subscribed to HS_DESC the whole time")
    out.append("$ python3 og_client.py listen %s 900 A.json" % H)
    out.append(read(tag + ".A.out"))
    out.append(events(a["events"]))
    return "\n".join(out) + "\n"


def newnym(tag, v):
    a = json.load(open(os.path.join(d, tag + ".A.json")))
    out = ["# %s: gateway runs %s, profile 40_bisq merged with 30_whonix-default" % (tag, LABEL[v])]
    out.append("\n## workstation A, qube e2e-d4qw-wsa (10.137.0.6)")
    out.append("$ python3 og_client.py watch %s A.json %s" % (H, DDG))
    out.append(read(tag + ".A.out"))
    out.append("(A sent: %s; NEWNYM done at t=%.3fs)" % (
        "; ".join("%s -> %s" % (s["cmd"], s["reply"]) for s in a["steps"]), a["t_ready"]))
    out.append("\n## workstation B, qube e2e-d4qw-wsb (10.137.0.7), visits over its Tor SOCKS port (curl via uwt)")
    out.append("$ curl -sS -m 150 -o /dev/null http://%s.onion/    # control: A never looked this one up" % TPO)
    out.append("$ curl -sS -m 150 -o /dev/null https://%s.onion/   # after A's HSFETCH + SIGNAL NEWNYM" % DDG)
    out.append(read(tag + ".B.out"))
    out.append("\n## every HS_DESC event A received")
    out.append(events(a["events"]))
    return "\n".join(out) + "\n"


cases = [("shipped-bisq", "shipped", "bisq", "normal"), ("pr16-bisq", "pr16", "bisq", "normal"),
         ("fixed-bisq", "fixed", "bisq", "normal"), ("pr16-share", "pr16", "onionshare", "normal"),
         ("fixed-share", "fixed", "onionshare", "normal"),
         ("pr16-bisq-complain", "pr16", "bisq", "complain"),
         ("fixed-bisq-complain", "fixed", "bisq", "complain")]
for tag, v, p, m in cases:
    open(os.path.join(d, "traces", tag + ".txt"), "w").write(case(tag, v, p, m))
for tag, v in (("pr16-newnym", "pr16"), ("fixed-newnym", "fixed")):
    open(os.path.join(d, "traces", tag + ".txt"), "w").write(newnym(tag, v))
for tag in ("pr16-browse", "fixed-browse"):
    open(os.path.join(d, "traces", tag + ".txt"), "w").write(
        "# %s: normal browsing from both workstations through the gateway\n"
        "$ curl -sS -m 120 https://check.torproject.org/api/ip; "
        "curl -sS -m 120 -o /dev/null -w 'www.torproject.org HTTP %%{http_code}\\n' https://www.torproject.org/\n%s\n"
        % (tag, read(tag + ".browse.out")))
print(sorted(os.listdir(os.path.join(d, "traces"))))
