#!/usr/bin/python3
"""Markdown table of the launches in logs/*.jsonl (the setup checks in
sanity*.jsonl skipped), one row per batch, with the condition each batch
changed and the sdwdate clock steps that came after the browser had started,
then totals per disposable kind, browser and base template."""
import glob
import json
import os
import re
import sys

CONDITIONS = [
    (r"^A-", "baseline, dom0 screen 1024x768"),
    (r"^A2-", "baseline, dom0 screen 1024x768"),
    (r"^A3-", "baseline, dom0 screen 1920x1200"),
    (r"^N1-", "baseline with Tor"),
    (r"^E2back-(\d+)", "clock set back 120 s, {0} s after launch"),
    (r"^E2fwd-(\d+)", "clock set forward 120 s, {0} s after launch"),
    (r"^L1", "long pause (12-14 min), debug template"),
    (r"^L2", "long pause (75 min), debug template"),
    (r"^M2-", "monitor layout without physical size (Qubes default here)"),
    (r"^M7b-", "monitor layout with physical size, 0.5 s after unpause"),
    (r"^M9b-onecall-([0-9.]+)", "monitor layout with physical size, {0} s after unpause"),
    (r"^E3-", "CPU capped to 25 % of one core from unpause"),
    (r"^E1guid-(\d+)", "GUI daemon restarted {0} s after launch"),
    (r"^C1-", "Firefox ESR 153 instead of Tor Browser"),
    (r"^C2-", "Tor Browser in a Debian 13 disposable (no Whonix)"),
    (r"^C3-", "letterboxing off"),
    (r"^C4-", "software rendering off"),
]
TOR_DVMS = {"ws-dvm-tor", "ws-dvm-debug-tor", "ws-dvm-debug-tor-2", "ws-dvm-firefox-esr",
            "ws-dvm-noletterbox", "ws-dvm-nosoftrender"}
DEBIAN_DVMS = {"debian-dvm"}


def condition(label):
    for pat, text in CONDITIONS:
        m = re.match(pat, label)
        if m:
            return text.format(*m.groups())
    return label


def late_steps(rec):
    clock = (rec.get("detect") or {}).get("clock") or {}
    start = clock.get("tb_start_uptime_s")
    if start is None:
        return []
    return [(s["delta_s"], round(s["t"] - start, 1)) for s in clock.get("sdwdate") or []
            if s.get("t") is not None and s["t"] > start and s["delta_s"] < 0]


def browser(rec):
    cls = (((rec.get("detect") or {}).get("window") or {}).get("class") or "")
    return "Firefox ESR" if "firefox-esr" in cls else "Tor Browser"


def span(values):
    lo, hi = min(values), max(values)
    return "%g" % lo if lo == hi else "%g-%g" % (lo, hi)


def main(logdir):
    print("| Batch | Condition | Disposable | Network | Pause (s) | Launches | Frozen | sdwdate set the clock back after the browser started |")
    print("|---|---|---|---|---|---|---|---|")
    totals = {}
    batches = []
    for path in glob.glob(os.path.join(logdir, "*.jsonl")):
        label = os.path.basename(path)[:-6]
        recs = [json.loads(line) for line in open(path) if line.strip()]
        if recs and not label.startswith("sanity"):
            batches.append((recs[0].get("dom0_utc", ""), label, recs))
    for _, label, recs in sorted(batches):
        mode = "preloaded" if recs[0].get("mode") == "preload" else "normal"
        dvm = recs[0].get("dvm", "")
        net = "none" if dvm in DEBIAN_DVMS else ("Tor" if dvm in TOR_DVMS else "gateway without Tor")
        base = "Debian 13" if dvm in DEBIAN_DVMS else "Whonix 18"
        valid = [r for r in recs if r.get("verdict") in ("ok", "frozen")]
        frozen = sum(r["verdict"] == "frozen" for r in valid)
        for r in valid:
            total = totals.setdefault((mode, browser(r), base), [0, 0])
            total[0] += 1
            total[1] += r["verdict"] == "frozen"
        pauses = [r["paused_for_s"] for r in recs if r.get("paused_for_s") is not None]
        steps = [late_steps(r) for r in valid]
        stepped = [s for s in steps if s]
        if stepped:
            deltas = [-d for s in stepped for d, _ in s]
            after = [a for s in stepped for _, a in s]
            late = "%d of %d (%s s back, %s s after start)" % (len(stepped), len(valid), span(deltas), span(after))
        else:
            late = "none" if net == "Tor" else "-"
        print("| %s | %s | %s | %s | %s | %d | %d | %s |" % (
            label, condition(label), mode, net, span([round(p) for p in pauses]) if pauses else "-",
            len(valid), frozen, late))
    print()
    for (mode, name, base), (n, f) in sorted(totals.items(), reverse=True):
        print("TOTAL %s %s in %s: launches=%d frozen=%d" % (mode, name, base, n, f))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "logs")
