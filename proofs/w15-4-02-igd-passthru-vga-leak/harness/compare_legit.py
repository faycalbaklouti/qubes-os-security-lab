#!/usr/bin/env python3
import re
import subprocess
import sys

LEGIT = [
    "detect_igd_vga", "detect_igd_display",
    "grant_igd_vga_unchanged", "grant_igd_display_unchanged",
    "grant_igd_plus_arc_unchanged", "grant_igd_nostub_unchanged",
    "detach_arc_leaves_igd_alone", "detach_failed_not_forced_noop",
]


def run(binary):
    out = subprocess.run([binary, "-v"], capture_output=True, text=True).stdout
    scen = {}
    cur = None
    for line in out.splitlines():
        m = re.match(r"RESULT (\S+)\s+(PASS|FAIL)", line)
        if m:
            cur = m.group(1)
            scen[cur] = {"status": m.group(2), "calls": []}
        elif cur and line.startswith("   call["):
            scen[cur]["calls"].append(re.sub(r"^\s+call\[\d+\] ", "", line))
    return scen


def main():
    before, after = run(sys.argv[1]), run(sys.argv[2])
    same = 0
    total_calls = 0
    for name in LEGIT:
        if name not in before and name not in after:
            continue
        b, a = before.get(name), after.get(name)
        if b == a and a["status"] == "PASS":
            same += 1
            total_calls += len(a["calls"])
        else:
            print("DIFFERENT %s\n  before: %s\n  after:  %s" % (name, b, a))
    names = [n for n in LEGIT if n in before or n in after]
    print("%s vs %s: %d/%d legitimate scenarios identical and passing (%d recorded calls compared)"
          % (sys.argv[1].split("/")[-1], sys.argv[2].split("/")[-1], same,
             len(names), total_calls))
    sys.exit(0 if same == len(names) else 1)


main()
