#!/usr/bin/python3
# usage: validate_runs.py LOGDIR, or validate_runs.py --selftest
# The trial scripts don't stop on errors, so this checks from their records
# that every run in LOGDIR is complete and consistent. It prints one line per
# run and a summary per comparison arm, and exits 1 if a required run is
# missing, incomplete or fails a check. A cycle is "timed" when the trace
# shows a reclaim timer run within 50 ms after the expiry the victim aimed at,
# and "handler during free" when a timer run's trace timestamp lies inside the
# interval the victim measured around its free call (both CLOCK_MONOTONIC).
import os
import re
import sys
import tempfile

COMMON = {"seconds": "60", "cap": "5", "lead_ms": "20", "delay_ms": "0.2"}
ARMS = {
    "b618": dict(COMMON, kernel="6.18.66-2.fc41", pool="8192"),
    "c618": dict(COMMON, kernel="6.18.66-2.fc41", pool="16384"),
    "c739": dict(COMMON, kernel="7.3.9-1.fc41", pool="16384"),
    "cfix": dict(COMMON, kernel="7.3.9-104.fc41", pool="16384"),
}
COMPARISON = ["%s-%d" % (arm, i) for arm in ARMS for i in range(1, 6)]
REQUIRED = {name: ARMS[name.rsplit("-", 1)[0]] for name in COMPARISON}
REQUIRED.update({
    "net618": {"kernel": "6.18.66-2.fc41", "iterations": "6", "cap": "20"},
    "net739": {"kernel": "7.3.9-1.fc41", "iterations": "6", "cap": "20"},
    "net618-control": {"kernel": "6.18.66-2.fc41", "seconds": "15", "cap": "0", "pool": "1024"},
    "net739-control": {"kernel": "7.3.9-1.fc41", "seconds": "15", "cap": "0", "pool": "1024"},
})
CYCLE = re.compile(r"^cycle (\d+) fire=\S+ loop=(\S+)\.\.(\S+)ms handler_runs_ms=\[([^\]]*)\] warnings=(\d+)$", re.M)


def text(path):
    try:
        with open(path, errors="replace") as f:
            return f.read()
    except FileNotFoundError:
        return None


def settings(run):
    return dict(re.findall(r"(\w+)=(\S+)", run.split("\n", 1)[0]))


def uname_for(kernel):
    version, dist = kernel.rsplit(".", 1)
    return "%s.qubes.%s.x86_64" % (version, dist)


def capped(run, cap):
    m = re.search(r"^Name +ID +Weight +Cap\n\S+ +\d+ +\d+ +(\d+)$", run, re.M)
    return bool(m) and m.group(1) == cap


def warnings(dmesg):
    logged = len(re.findall(r"WARNING:.*gnttab_handle_deferred", dmesg))
    return logged, len(re.findall(r"WARNING:", dmesg)) - logged


def synth(d, run, s, comparison):
    victim, dmesg = text(os.path.join(d, "victim.log")), text(os.path.join(d, "dmesg.txt"))
    start = victim and re.search(r"^start uname=(\S+) warn_count=(\d+) (.*)$", victim, re.M)
    end = victim and re.search(r"^end cycles=(\d+) cycles_with_warning=(\d+) warn_count=(\d+) \(\+(\d+)\)$", victim, re.M)
    peer = re.search(r"^peer mapped=(\d+) unmapped=(\d+)$", run, re.M)
    if dmesg is None or not start or not end or not peer or "TRIAL_DONE" not in run:
        return ["records incomplete"], None
    bad = []
    if start.group(1) != uname_for(s["kernel"]):
        bad.append("kernel")
    # The victim prints the settings it ran with. They must match the trial
    # header, which check() compares with the required settings.
    reported = dict(re.findall(r"(\w+)=(\S+)", start.group(3)))
    for key in ("pool", "lead_ms", "delay_ms"):
        if reported.get(key) != s.get(key):
            bad.append("victim reports %s=%s" % (key, reported.get(key)))
    if not capped(run, s["cap"]):
        bad.append("cap")
    for who in ("victim", "peer"):
        if not re.search(r"^%s rc=0$" % who, run, re.M):
            bad.append(who + " exit code")
    numbers = []
    timed = during = warned = outside = total = 0
    for m in CYCLE.finditer(victim):
        first, last = float(m.group(2)), float(m.group(3))
        runs = [float(x) for x in m.group(4).split(",") if x.strip()]
        inside = any(first <= x <= last for x in runs)
        count = int(m.group(5))
        numbers.append(int(m.group(1)))
        timed += any(0 <= x <= 50 for x in runs)
        during += inside
        total += count
        warned += count > 0
        outside += count > 0 and not inside
    cycles = len(numbers)
    added = int(end.group(4))
    if numbers != list(range(1, cycles + 1)):
        bad.append("cycle lines not numbered 1 to %d" % cycles)
    if not cycles or int(end.group(1)) != cycles:
        bad.append("%d cycle lines, end line says %s" % (cycles, end.group(1)))
    if int(end.group(3)) - int(start.group(2)) != added:
        bad.append("warn_count %s at the start and %s at the end, end line says +%d"
                   % (start.group(2), end.group(3), added))
    if total != added or warned != int(end.group(2)):
        bad.append("cycle lines have %d warnings in %d cycles, end line %d in %s" % (total, warned, added, end.group(2)))
    if peer.group(1) != peer.group(2) or int(peer.group(1)) < cycles * int(s["pool"]):
        bad.append("peer map/unmap")
    if outside:
        bad.append("%d cycles warned without a timer run during the free" % outside)
    if comparison and not during:
        bad.append("no cycle had a timer run during its free")
    logged, other = warnings(dmesg)
    # The victim reads /sys/kernel/warn_count itself, so this check also holds
    # when the copy of the kernel log is empty.
    if added != logged or other:
        bad.append("warn_count +%d but %d grant-table and %d other warnings logged" % (added, logged, other))
    line = "cap %-2s cycles %2d timed %2d handler during free %2d warned cycles %2d warnings %2d" % (
        s["cap"], cycles, timed, during, warned, added)
    if os.path.basename(d).endswith("-control"):
        hits = dict(re.findall(r"^\s+(add_deferred|handle_deferred)\s+(\d+)",
                               text(os.path.join(d, "kprobe_profile.txt")) or "", re.M))
        if len(hits) != 2:
            bad.append("probe counters missing")
        elif hits["add_deferred"] != peer.group(1) or hits["handle_deferred"] != str(cycles):
            bad.append("probe counts")
        line += " probes add_deferred %s handle_deferred %s" % (hits.get("add_deferred", "-"), hits.get("handle_deferred", "-"))
    return bad, (line, cycles, during, warned, added)


def net(d, run, s):
    dmesg = text(os.path.join(d, "dmesg.txt"))
    probe = re.search(r"^add_deferred by task:\n(.*?)^handle_deferred runs: (\d+)$", run, re.M | re.S)
    if dmesg is None or not probe or "TRIAL_DONE" not in run:
        return ["records incomplete"], None
    n = int(s["iterations"])
    bad = []
    if not re.search(r"^%s$" % re.escape(uname_for(s["kernel"])), run, re.M):
        bad.append("kernel")
    if not capped(run, s["cap"]):
        bad.append("cap")
    replies = len(re.findall(r"^ping back rc=0$", run, re.M))
    rounds = [int(x) for x in re.findall(r"^iteration (\d+) done", run, re.M)]
    if replies != 2 * n + 1 or rounds != list(range(1, n + 1)):
        bad.append("steps")
    removed = dmesg.count("device forcefully removed from xenstore")
    attached = dmesg.count("backend supports XDP headroom")
    if removed != 2 * n or attached != 2 * n:
        bad.append("vif removals/attaches")
    calls = sum(int(line.split()[0]) for line in probe.group(1).splitlines() if line.strip())
    logged, other = warnings(dmesg)
    return bad, ("cap %-2s rounds %d ping replies %2d vif removed %2d attached %2d add_deferred %d handler runs %s"
                 " grant-table warnings %d other %d" % (s["cap"], len(rounds), replies, removed, attached, calls,
                                                         probe.group(2), logged, other),)


def check(root, name):
    d = os.path.join(root, name)
    run = text(os.path.join(d, "run.log")) or ""
    s = settings(run)
    if "iterations" in s:
        bad, res = net(d, run, s)
    elif "seconds" in s:
        bad, res = synth(d, run, s, name in COMPARISON)
    else:
        bad, res = ["unknown run.log format"], None
    if any(s.get(key) != value for key, value in REQUIRED.get(name, {}).items()):
        bad = ["settings differ from the required ones for %s" % name] + bad
    return s, bad, res


def main(root):
    names = sorted(n for n in os.listdir(root) if os.path.isfile(os.path.join(root, n, "run.log")))
    failed = []
    arms = {arm: [0] * 5 for arm in ARMS}
    for name in names:
        s, bad, res = check(root, name)
        print("%-4s %-14s %-15s %s%s%s" % ("ok" if not bad else "FAIL", name, s.get("kernel", "?"), res[0] if res else "",
                                           "" if name in REQUIRED else " (preliminary)",
                                           "" if not bad else "  (" + ", ".join(bad) + ")"))
        if bad and name in REQUIRED:
            failed.append(name)
        elif not bad and name in COMPARISON:
            arm = name.rsplit("-", 1)[0]
            arms[arm] = [a + b for a, b in zip(arms[arm], (1,) + res[1:])]
    for arm in ARMS:
        print("%s: %d runs, %d cycles, handler during free in %d, warned in %d cycles, %d warnings" % ((arm,) + tuple(arms[arm])))
    missing = [n for n in REQUIRED if n not in names]
    print("%d required runs checked, %d failed, %d missing%s" % (len(REQUIRED) - len(missing), len(failed), len(missing),
                                                                ": " + ", ".join(missing) if missing else ""))
    return 1 if failed or missing else 0


def selftest():
    run = ("start=t kernel=7.3.9-1.fc41 seconds=60 cap=5 pool=2 lead_ms=20 delay_ms=0.2\n"
           "Name ID Weight Cap\nq 1 256 5\nvictim rc=0\npeer rc=0\npeer mapped=4 unmapped=4\nTRIAL_DONE\n")
    victim = ("start uname=7.3.9-1.qubes.fc41.x86_64 warn_count=0 pool=2 lead_ms=20 delay_ms=0.2\n"
              "cycle 1 fire=1 loop=-20.00..30.00ms handler_runs_ms=[-990.0, 5.0] warnings=1\n"
              "cycle 2 fire=2 loop=-20.00..30.00ms handler_runs_ms=[-995.0, 6.0] warnings=0\n"
              "end cycles=2 cycles_with_warning=1 warn_count=1 (+1)\n")
    dmesg = "WARNING: x at gnttab_handle_deferred+0x2db/0x310\n"
    control = run.replace("cap=5", "cap=0").replace("q 1 256 5", "q 1 256 0")
    net = ("start=t kernel=7.3.9-1.fc41 iterations=2 cap=20\n7.3.9-1.qubes.fc41.x86_64\nName ID Weight Cap\nq 1 256 20\n"
           + "ping back rc=0\n" * 5 + "iteration 1 done\niteration 2 done\n"
           "add_deferred by task:\nhandle_deferred runs: 0\nTRIAL_DONE\n")
    vifs = "device forcefully removed from xenstore\n" * 4 + "backend supports XDP headroom\n" * 4
    cases = {
        "good": ("c739-1", run, victim, dmesg, []),
        "cycle sum": ("c739-1", run, victim.replace("6.0] warnings=0", "6.0] warnings=1"), dmesg, ["cycle lines have"]),
        "hit count": ("c739-1", run, victim.replace("cycles_with_warning=1", "cycles_with_warning=2"), dmesg,
                      ["cycle lines have"]),
        "no exposure": ("c739-1", run, victim.replace("5.0] warnings=1", "45.0] warnings=0").replace("6.0]", "46.0]")
                        .replace("=1 warn_count=1 (+1)", "=0 warn_count=0 (+0)"), "", ["no cycle had"]),
        "no victim log": ("c739-1", run, None, dmesg, ["records incomplete"]),
        "wrong arm": ("c739-1", run.replace("pool=2", "pool=3"), victim, dmesg, ["settings differ"]),
        "start counter": ("c739-1", run, victim.replace("warn_count=0", "warn_count=42"), dmesg,
                          ["warn_count 42 at the start"]),
        "end counter": ("c739-1", run, victim.replace("warn_count=1 (+1)", "warn_count=42 (+1)"), dmesg,
                        ["and 42 at the end"]),
        "victim pool": ("c739-1", run, victim.replace(" pool=2 ", " pool=3 "), dmesg, ["victim reports pool=3"]),
        "victim lead": ("c739-1", run, victim.replace("lead_ms=20", "lead_ms=10"), dmesg, ["victim reports lead_ms=10"]),
        "victim delay": ("c739-1", run, victim.replace("delay_ms=0.2", "delay_ms=1"), dmesg, ["victim reports delay_ms=1"]),
        "cycle numbers": ("c739-1", run, victim.replace("cycle 2 ", "cycle 1 "), dmesg, ["cycle lines not numbered"]),
        "control without probes": ("net739-control", control, victim, dmesg, ["probe counters missing"]),
        "network run": ("net-test", net, None, vifs, []),
        "round numbers": ("net-test", net.replace("iteration 2 ", "iteration 1 "), None, vifs, ["steps"]),
        "no probe summary": ("net739", "start=t kernel=7.3.9-1.fc41 iterations=6 cap=20\nTRIAL_DONE\n", None, "",
                             ["records incomplete"]),
    }
    with tempfile.TemporaryDirectory() as root:
        REQUIRED["c739-1"] = dict(ARMS["c739"], pool="2")
        for case, (name, r, v, m, expect) in cases.items():
            d = os.path.join(root, name)
            os.makedirs(d, exist_ok=True)
            for log, body in (("run.log", r), ("victim.log", v), ("dmesg.txt", m)):
                path = os.path.join(d, log)
                if os.path.exists(path):
                    os.remove(path)
                if body is not None:
                    with open(path, "w") as f:
                        f.write(body)
            _, bad, _ = check(root, name)
            assert all(any(e in b for b in bad) for e in expect) and (bad if expect else not bad), (case, bad)
    print("selftest ok")


if __name__ == "__main__":
    if sys.argv[1] == "--selftest":
        selftest()
    else:
        sys.exit(main(sys.argv[1]))
