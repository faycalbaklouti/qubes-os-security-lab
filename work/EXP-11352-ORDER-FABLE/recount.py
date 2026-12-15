#!/usr/bin/python3
import collections
import os
import re
import sys

pf = sys.argv[1]
runs_dir = os.path.join(pf, "runs")
runs = sorted(os.listdir(runs_dir))
problems = []


def note(msg):
    problems.append(msg)
    print("  !! " + msg)


def clock(s):
    h, m, sec = s.split(":")
    return int(h) * 3600 + int(m) * 60 + float(sec)


def events(run):
    out = []
    for line in open(os.path.join(runs_dir, run, "events.log"), errors="replace"):
        f = line.rstrip("\n").split(" ", 3)
        if len(f) == 4:
            out.append((float(f[0]), f[1], f[3]))
    return out


def arrivals(run):
    out = []
    p = os.path.join(runs_dir, run, "arrivals.txt")
    if not os.path.exists(p):
        return out
    for line in open(p, errors="replace"):
        q = line.split()
        try:
            t = float(q[0])
            tu = float(q[1])
        except (ValueError, IndexError):
            continue
        if len(q) >= 10 and q[4] == "udp" and q[6] == "O352":
            out.append((t, tu, q[8]))
        elif len(q) >= 6 and q[4] == "tcpsyn":
            out.append((t, tu, "tcp"))
    return out


def totals(run):
    ev = events(run)
    a, b = ev[0][0], ev[-1][0]
    c = collections.Counter(k for t, _, k in arrivals(run) if a <= t < b)
    return c["ok"], c["f77"], c["f78"], c["tcp"]


print("== 1. runs and totals against runs.md")
md = {}
for line in open(os.path.join(pf, "runs.md")):
    m = re.match(r"\| `([^`]+)` \| (.*?) \| (\d+) \| (\d+) / (\d+) / (\d+) \|", line)
    if m:
        md[m.group(1)] = (m.group(2), int(m.group(3)), int(m.group(4)), int(m.group(5)), int(m.group(6)))
print("  run folders: %d, rows in runs.md: %d" % (len(runs), len(md)))
mism = 0
tot = {}
for r in runs:
    tot[r] = totals(r)
    if r not in md or md[r][1:] != tot[r]:
        mism += 1
        note("%s: recount %s, runs.md %s" % (r, tot[r], md.get(r)))
print("  mismatches: %d" % mism)
groups = collections.Counter(re.match(r"[A-Z]\d+b?", r).group(0) for r in runs)
print("  runs per group: " + ", ".join("%s=%d" % kv for kv in sorted(groups.items())))

NET_DONE = re.compile(r"T(\d\d:\d\d:\d\d\.\d+)\+00:00 \S+ systemd\[1\]: Finished qubes-network\.service")
FW_STARTED = re.compile(r"T(\d\d:\d\d:\d\d\.\d+)\+00:00 \S+ systemd\[1\]: Started qubes-firewall\.service")
FW_FAILED = re.compile(r"T(\d\d:\d\d:\d\d\.\d+)\+00:00 \S+ systemd\[1\]: Failed to start qubes-firewall\.service")

print("== 2. start-up runs (A1, A2, A3): request against the end of qubes-network")
early, late = [], []
first_arrival_gap = []
for r in runs:
    if not re.match(r"A[123]-", r):
        continue
    ev = events(r)
    req = next(e for e in ev if e[2].startswith("qvm-start client (firewall qube state"))
    state = re.search(r"state (\w+)\)", req[2]).group(1)
    fw = open(os.path.join(runs_dir, r, "fw-end.txt"), errors="replace").read()
    done = clock(NET_DONE.findall(fw)[-1])
    delta = clock(req[1]) - done
    (early if delta < 0 else late).append((r, state, delta))
    day0 = req[0] - clock(req[1])
    arr = [(t, tu, k) for t, tu, k in arrivals(r) if t >= req[0]]
    if arr:
        first = min(arr, key=lambda x: x[1])
        first_arrival_gap.append((r, first[1] - day0 - done, first[0] - day0 - done, first[2]))
    if tot[r][1:] != (0, 0, 0):
        note("%s has blocked packets %s" % (r, tot[r]))
print("  started while the firewall qube booted: %d (states %s), request %.2f to %.2f s before qubes-network finished"
      % (len(early), sorted(set(s for _, s, _ in early)), min(-d for _, _, d in early), max(-d for _, _, d in early)))
for g in ("A1", "A2", "A3"):
    print("    %s: %d early, %d late" % (g, sum(1 for r, _, _ in early if r.startswith(g)), sum(1 for r, _, _ in late if r.startswith(g))))
print("  started after it: %d (%s), %.2f to %.2f s after"
      % (len(late), ", ".join(r for r, _, _ in late), min(d for _, _, d in late), max(d for _, _, d in late)))
print("  first packet at upstream after the request, minus end of qubes-network (s), early runs only:")
gaps = [g for g in first_arrival_gap if any(g[0] == r for r, _, _ in early)]
print("    by the upstream clock: min %.3f max %.3f; by dom0's stamp: min %.3f max %.3f; kinds %s"
      % (min(g[1] for g in gaps), max(g[1] for g in gaps), min(g[2] for g in gaps), max(g[2] for g in gaps), sorted(set(g[3] for g in gaps))))
neg = [g for g in gaps if g[1] < 0]
print("    runs with a packet before qubes-network finished (upstream clock): %d %s" % (len(neg), [(g[0], round(g[1], 3)) for g in neg]))

print("== 3. A2 delayed starts: what the firewall qube's interface received while forwarding was off")
for r in runs:
    if not r.startswith("A2-"):
        continue
    fw = open(os.path.join(runs_dir, r, "fw-end.txt"), errors="replace").read()
    rows = re.findall(r"^(\d+\.\d+) ip_forward=(\d) tables=\[(.*?)\] (\S+):rx=(\d+),tx=\d+ network=(\w+)", fw, re.M)
    if not rows:
        note("%s: no slow-start rows" % r)
        continue
    bad = [x for x in rows if x[1] != "0" or x[5] != "inactive" or "table ip qubes-firewall" not in x[2]]
    rx = [int(x[4]) for x in rows]
    nz = [float(x[0]) for x in rows if int(x[4]) > 0]
    span = nz[-1] - nz[0] if nz else 0.0
    last0 = max([float(x[0]) for x in rows if int(x[4]) == 0] or [float(rows[0][0])])
    print("  %s: %d samples, rx max %d, samples with forwarding on or network active or no table: %d, rx>0 for %.1f s (%.1f s from the last zero sample)"
          % (r, len(rows), max(rx), len(bad), span, float(rows[-1][0]) - last0))
    hold = re.findall(r"T(\d\d:\d\d:\d\d\.\d+)\+00:00 \S+ systemd\[1\]: Start(?:ing|ed) qubes-firewall\.service", fw)
    if len(hold) >= 2:
        print("    qubes-firewall Starting to Started: %.1f s" % (clock(hold[1]) - clock(hold[0])))

print("== 4. stops with the client connected (B2 force, B3 poweroff inside, B4 kill, B5 both)")
kinds = collections.OrderedDict((("B2", []), ("B3", []), ("B4", []), ("B5", [])))
for r in runs:
    g = r[:2]
    if g not in kinds:
        continue
    ev = events(r)
    stop = next(e for e in ev if e[2].startswith("stop: "))
    again = next(e for e in ev if e[2] == "start again")
    ok = [t for t, _, k in arrivals(r) if k == "ok" and stop[0] <= t < again[0]]
    kinds[g].append((r, (max(ok) - stop[0]) if ok else None, tot[r][1:]))
allstops = 0
for g, rows in kinds.items():
    allstops += len(rows)
    d = [x[1] for x in rows if x[1] is not None]
    blocked = [x for x in rows if x[2] != (0, 0, 0)]
    print("  %s: %d runs, allowed traffic stopped %.2f to %.2f s after the request, runs with blocked packets: %d"
          % (g, len(rows), min(d), max(d), len(blocked)))
print("  stops in all: %d" % allstops)
b1 = events("B1-plain")
print("  B1-plain: " + next(e[2] for e in b1 if "rc=" in e[2]) + " | " + next(e[2] for e in b1 if e[2].startswith("states")))

print("== 5. firewall qube started again with the client running (after B2, B3, B4), and B5 restarts")
again_fw = [r for r in runs if r[:2] in ("B2", "B3", "B4") and any("qvm-start firewall qube rc=0" in e[2] for e in events(r))]
again_cl = [r for r in runs if r[:2] == "B5" and any("qvm-start client (starts the firewall qube first) rc=0" in e[2] for e in events(r))]
print("  restarts of the firewall qube alone: %d, all 0/0/0: %s" % (len(again_fw), all(tot[r][1:] == (0, 0, 0) for r in again_fw)))
print("  client started with its firewall qube halted (after B5): %d, all 0/0/0: %s" % (len(again_cl), all(tot[r][1:] == (0, 0, 0) for r in again_cl)))

print("== 6. client started while its firewall qube shut down (A4, A4b)")
for r in runs:
    if not r.startswith("A4"):
        continue
    ev = events(r)
    req = next(e for e in ev if e[2].startswith("qvm-start client (firewall qube state"))
    ret = next(e for e in ev if e[2].startswith("qvm-start client returned"))
    print("  %s: state %s -> %s | arrivals ok=%d blocked=%s" % (
        r, re.search(r"state (\w+)\)", req[2]).group(1), ret[2][26:110].strip(), tot[r][0], tot[r][1:]))

print("== 7. injected start failure (A5)")
for r in ("A5-fail-once-d0", "A5-fail-always-d0"):
    fw = open(os.path.join(runs_dir, r, "fw-end.txt"), errors="replace").read()
    failed = FW_FAILED.findall(fw)
    done = NET_DONE.findall(fw)
    started = FW_STARTED.findall(fw)
    line = "  %s: blocked %s, failed starts logged: %d" % (r, tot[r][1:], len(failed))
    if failed and done:
        line += ", forwarding on %.2f s after the first failed start" % (clock(done[0]) - clock(failed[0]))
    if started and done:
        line += ", service started %.2f s after forwarding came on" % (clock(started[0]) - clock(done[0]))
    print(line)
    blocked = sorted(t for t, _, k in arrivals(r) if k in ("f77", "f78", "tcp"))
    if blocked:
        print("    blocked packets arrived over %.2f s (dom0 stamps %.3f to %.3f)" % (blocked[-1] - blocked[0], blocked[0], blocked[-1]))
    ev = events(r)
    print("    " + " | ".join(e[2] for e in ev if "returned" in e[2]))
    m = re.search(r"NRestarts=(\d+)", fw)
    print("    NRestarts at the end: %s; qubes-firewall table at the end: %s" % (m.group(1) if m else "?", "table ip qubes-firewall" in fw.split("--- journal")[0]))

print("== 8. service stopped, killed, crashed, reloaded by hand (C1 to C4)")
ev = events("C1-restart")
arr = arrivals("C1-restart")
rs = [e for e in ev if e[2].startswith("systemctl restart")]
for i, e in enumerate(rs):
    end = rs[i + 1][0] if i + 1 < len(rs) else ev[-1][0]
    b = sorted(t for t, _, k in arr if k != "ok" and e[0] <= t < end)
    c = collections.Counter(k for t, _, k in arr if e[0] <= t < end)
    print("  C1 restart %d: blocked %d/%d/%d within %.0f ms" % (i + 1, c["f77"], c["f78"], c["tcp"], (b[-1] - b[0]) * 1000 if b else 0))
print("  C1 total %s; C2 %s; C3 %s; C4 %s" % (tot["C1-restart"][1:], tot["C2-sigkill"][1:], tot["C3-exception"][1:], tot["C4-reload"][1:]))
c2 = open(os.path.join(runs_dir, "C2-sigkill", "states.txt")).read()
print("  C2: SIGKILL events %d, state lines with the qubes-firewall table: %d" % (
    sum(1 for e in events("C2-sigkill") if e[2].startswith("SIGKILL")), c2.count("table ip qubes-firewall")))
c3 = open(os.path.join(runs_dir, "C3-exception", "states.txt")).read()
nr = [int(x) for x in re.findall(r"NRestarts=(\d+)", c3)]
c3e = events("C3-exception")
t_bad = next(e[0] for e in c3e if e[2].startswith("malformed rule"))
t_fix = next(e[0] for e in c3e if e[2].startswith("rules rewritten"))
print("  C3: NRestarts %s, samples with the table: %d of %d, bad rule in place for %.1f s" % (nr, c3.count("table ip qubes-firewall"), len(nr), t_fix - t_bad))
print("  C4: reload events %d" % sum(1 for e in events("C4-reload") if e[2].startswith("systemctl reload")))

print("== 9. net qube switches (D1, D2)")
for g, label in (("D1", "qvm-prefs client netvm fw2"), ("D2", "qvm-prefs client netvm fw (fw still holds the open rules)")):
    rows = []
    for r in runs:
        if not r.startswith(g):
            continue
        ev = events(r)
        sw = next(e for e in ev if e[2] == label)
        end = next(e for e in ev if e[2] == "window end") if g == "D2" else next(e for e in ev if e[2] == "qvm-prefs client netvm fw")
        c = collections.Counter(k for t, _, k in arrivals(r) if sw[0] <= t < end[0])
        rows.append((r, c["ok"], c["f77"], c["f78"], c["tcp"]))
    print("  %s: %d runs, blocked after the switch: %s" % (g, len(rows), sorted(set(x[2:] for x in rows))))
stale = [open(os.path.join(runs_dir, r, "fw-stale-chain.txt")).read() for r in runs if r.startswith("D2")]
after = [open(os.path.join(runs_dir, r, "fw-chain-after.txt")).read() for r in runs if r.startswith("D2")]
print("  D2: old chain was a bare accept in %d of %d runs; chain after names the one allowed destination in %d"
      % (sum(1 for s in stale if re.search(r"\{\s*accept\s", s)), len(stale), sum(1 for s in after if "ip daddr 203.0.113.10 udp dport 9999 accept" in s)))
print("  D2 rules in qubes-env.txt name hosts? %s" % ("dsthost" in open(os.path.join(pf, "qubes-env.txt")).read()))

print("== 10. odd traffic (E1)")
for r in runs:
    if not r.startswith("E1"):
        continue
    s = open(os.path.join(runs_dir, r, "stress-out.txt")).read().strip()
    before = open(os.path.join(runs_dir, r, "fw-before.txt")).read()
    end = open(os.path.join(runs_dir, r, "fw-end.txt")).read()
    pid = (re.search(r"MainPID=(\d+)", before).group(1), re.search(r"MainPID=(\d+)", end).group(1))
    nrs = (re.search(r"NRestarts=(\d+)", before).group(1), re.search(r"NRestarts=(\d+)", end).group(1))
    switches = sum(1 for e in events(r) if e[2].startswith("rules "))
    print("  %s: %s" % (r, s))
    print("    MainPID %s -> %s, NRestarts %s -> %s, rule switches logged: %d" % (pid[0], pid[1], nrs[0], nrs[1], switches))
print("  " + open(os.path.join(pf, "E1-journal-window.txt")).read().replace("\n", " | "))

print("== 11. console stop order")
txt = re.sub(r"\x1b\[[0-9;]*m|\.\[[0-9;]*m", "", open(os.path.join(pf, "console-stop-order-firewall.txt"), errors="replace").read())
seq = re.findall(r"(Stopped|Stopping) (qubes-network|qubes-firewall)\.service", txt)
good = bad = 0
state = None
for verb, unit in seq:
    if verb == "Stopped" and unit == "qubes-network":
        state = "net-stopped"
    elif verb == "Stopping" and unit == "qubes-firewall":
        if state == "net-stopped":
            good += 1
        else:
            bad += 1
        state = None
print("  shutdowns where qubes-network had stopped before qubes-firewall began to stop: %d, otherwise: %d" % (good, bad))
print("  " + open(os.path.join(pf, "console-stop-order-summary.txt")).read().strip())

print("== 12. second check (Debian 13, IPv6 state)")
sc = os.path.join(pf, "second-check")
ev = [l.rstrip("\n").split(" ", 2) for l in open(os.path.join(sc, "debian-13-events.log"))]
t_req = float(next(e[0] for e in ev if "starting c1" in e[2]))
t_force = float(next(e[0] for e in ev if "qvm-shutdown --force" in e[2]))
fw = open(os.path.join(sc, "debian-13-firewall-start.txt")).read()
day0 = float(ev[0][0]) - clock(ev[0][1])
done = day0 + clock(NET_DONE.findall(fw)[-1])
hold = re.findall(r"T(\d\d:\d\d:\d\d\.\d+)\+00:00 \S+ systemd\[1\]: Start(?:ing|ed) qubes-firewall\.service", fw)
rows = re.findall(r"^(\d+\.\d+) ip_forward=(\d) net=(\w+) tables=\[(.*?)\] vifs=\[ (\S+):rx=(\d+)\]", fw, re.M)
arr = []
for line in open(os.path.join(sc, "debian-13-arrivals.txt")):
    q = line.split()
    arr.append((float(q[0]), float(q[1]), q[8] if q[4].startswith("udp") else "tcp"))
c = collections.Counter(k for _, _, k in arr)
print("  start request %.2f s before qubes-network finished; hook held qubes-firewall for %.1f s" % (done - t_req, clock(hold[1]) - clock(hold[0])))
print("  samples %d, all with forwarding off and network inactive and the table present: %s, rx at the last sample %s"
      % (len(rows), all(x[1] == "0" and x[2] == "inactive" and "table ip qubes-firewall" in x[3] for x in rows), rows[-1][5]))
print("  arrivals %s; first arrival minus end of qubes-network: %.3f s by the upstream clock, %.3f s by dom0's stamp"
      % (dict(c), min(a[1] for a in arr) - done, min(a[0] for a in arr) - done))
ok_after = [t for t, _, k in arr if k == "ok" and t >= t_force]
print("  forced shutdown: allowed traffic stopped %.2f s after the request" % (max(ok_after) - t_force))
con = re.sub(r"\.\[[0-9;]*m", "", open(os.path.join(sc, "debian-13-console-shutdown.txt"), errors="replace").read())
i1 = con.find("Stopped qubes-network.service")
i2 = con.find("Stopping qubes-firewall.service")
print("  console: 'Stopped qubes-network.service' before 'Stopping qubes-firewall.service': %s" % (0 <= i1 < i2))
env = open(os.path.join(sc, "debian-13-env.txt")).read()
print("  " + " | ".join(re.findall(r"ii  (qubes-core-agent-networking\s+\S+|systemd\s+\S+)", env)) + " | firewall.py sha256 " + re.search(r"([0-9a-f]{64})  /usr/lib/python3/dist-packages/qubesagent/firewall.py", env).group(1)[:12])
v6 = open(os.path.join(sc, "ipv6-state.txt")).read()
print("  IPv6 state: %s | %s | forward chain policy drop: %s" % (
    re.search(r"ipv4_fwd=\d", v6).group(0), re.search(r"ipv6_fwd=\d", v6).group(0),
    bool(re.search(r"chain forward \{\s*type filter hook forward priority filter; policy drop;", v6))))

print("== 13. packets at upstream between the start request and 0.5 s before qubes-network finished (clock margin)")
MARGIN = 0.5
during = {}
for r in runs:
    if not re.match(r"A[123]-", r):
        continue
    ev = events(r)
    req = next(e for e in ev if e[2].startswith("qvm-start client (firewall qube state"))
    fw = open(os.path.join(runs_dir, r, "fw-end.txt"), errors="replace").read()
    day0 = req[0] - clock(req[1])
    done = day0 + clock(NET_DONE.findall(fw)[-1])
    if done - MARGIN > req[0]:
        during[r] = sum(1 for t, tu, k in arrivals(r) if req[0] <= t < done - MARGIN or req[0] <= tu < done - MARGIN)
print("  runs with such a window: %d, packets in it: %s" % (len(during), sorted(set(during.values()))))
print("  A2 windows: " + ", ".join("%s=%d" % (r, n) for r, n in sorted(during.items()) if r.startswith("A2")))
deb_during = sum(1 for t, tu, k in arr if t < done_deb - MARGIN or tu < done_deb - MARGIN) if False else None

print("== 14. E1: rule switches while the odd traffic ran")
for r in runs:
    if not r.startswith("E1"):
        continue
    ev = events(r)
    t0 = next(e[0] for e in ev if e[2].startswith("stress 40 s"))
    t1 = next(e[0] for e in ev if e[2] == "stress finished")
    inside = [e[2] for e in ev if t0 < e[0] < t1 and e[2].startswith("rules ")]
    after = [e[2] for e in ev if e[0] > t1 and e[2].startswith("rules ")]
    print("  %s: traffic ran %.1f s; switches during it: %d %s; after it: %s" % (r, t1 - t0, len(inside), inside, after))
print("== problems: %d" % len(problems))
