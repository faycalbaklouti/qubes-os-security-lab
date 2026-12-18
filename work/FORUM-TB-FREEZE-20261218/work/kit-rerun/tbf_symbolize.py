#!/usr/bin/python3
"""Symbolize the main-thread samples of a Gecko profile written by Tor Browser
after `kill -USR1 PID; sleep 10; kill -USR2 PID` (profile_0_PID.json).

usage: tbf_symbolize.py PROFILE[.gz]|tb-freeze-report.txt DEBUG_DIR [TOP]
DEBUG_DIR holds Tor Browser's published debug files (tor-browser/Browser/.debug
from tor-browser-debug-symbols-linux-x86_64-VERSION.tar.xz)."""
import collections
import gzip
import json
import os
import re
import subprocess
import sys

NATIVE = re.compile(r"0x[0-9a-fA-F]+")
REPORT_FRAME = re.compile(r"\s*([A-Za-z0-9._+-]+)\+0x([0-9a-fA-F]+)")


def load(path):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt") as f:
        return json.load(f)


def main_thread(profile):
    for t in profile["threads"]:
        if t.get("name") == "GeckoMain" and t.get("processType", "default") == "default":
            return t
    raise SystemExit("no parent-process GeckoMain thread in profile")


def column(table, name):
    return table["schema"][name]


def stacks(thread):
    samples, st, ft = thread["samples"], thread["stackTable"], thread["frameTable"]
    s_stack = column(samples, "stack")
    st_prefix, st_frame = column(st, "prefix"), column(st, "frame")
    ft_loc = column(ft, "location")
    strings = thread["stringTable"]
    counts = collections.Counter(row[s_stack] for row in samples["data"] if row[s_stack] is not None)

    def frames(idx):
        out = []
        while idx is not None:
            row = st["data"][idx]
            out.append(strings[ft["data"][row[st_frame]][ft_loc]])
            idx = row[st_prefix]
        return out
    return [(n, frames(i)) for i, n in counts.most_common()]


def resolver(libs, debug_dir):
    cache = {}

    def lib_for(addr):
        for lib in libs:
            if lib["start"] <= addr < lib["end"]:
                return lib
        return None

    def resolve(addrs):
        by_lib = collections.defaultdict(set)
        for a in addrs:
            lib = lib_for(a)
            if lib:
                by_lib[lib["debugName"]].add((a, a - lib["start"] + lib.get("offset", 0)))
        for name, items in by_lib.items():
            dbg = os.path.join(debug_dir, name)
            items = sorted(items)
            if os.path.basename(name) != name or not os.path.exists(dbg):
                for a, rva in items:
                    cache[a] = "%s+0x%x" % (name, rva)
                continue
            out = subprocess.run(["addr2line", "-f", "-C", "-e", dbg] + ["0x%x" % (rva - 1) for _, rva in items],
                                 capture_output=True, text=True).stdout.splitlines()
            for k, (a, rva) in enumerate(items):
                fn, loc = out[2 * k], out[2 * k + 1]
                cache[a] = "%s (%s) [%s+0x%x]" % (fn, loc.split("/build/")[-1].split("../")[-1], name, rva)
        return cache
    return resolve


def addr2line(debug_dir, name, offsets):
    dbg = os.path.join(debug_dir, name)
    if not os.path.exists(dbg) or not offsets:
        return {}
    out = subprocess.run(["addr2line", "-f", "-C", "-e", dbg] + ["0x%x" % (o - 1) for o in offsets],
                         capture_output=True, text=True).stdout.splitlines()
    return {o: "%s (%s)" % (out[2 * k], out[2 * k + 1].split("/build/")[-1].split("../")[-1])
            for k, o in enumerate(offsets)}


def symbolize_report(path, debug_dir):
    lines = open(path).read().splitlines()
    frames = [REPORT_FRAME.fullmatch(line) for line in lines]
    wanted = collections.defaultdict(set)
    for m in frames:
        if m:
            wanted[m.group(1)].add(int(m.group(2), 16))
    names = {(n, o): s for n, offs in wanted.items() for o, s in addr2line(debug_dir, n, sorted(offs)).items()}
    for line, m in zip(lines, frames):
        if m:
            print("  " + names.get((m.group(1), int(m.group(2), 16)), line.strip()))
        else:
            print(line)


def main():
    path, debug_dir = sys.argv[1], sys.argv[2]
    top = int(sys.argv[3]) if len(sys.argv) > 3 else 5
    if path.endswith(".txt"):
        symbolize_report(path, debug_dir)
        return
    profile = load(path)
    thread = main_thread(profile)
    st = stacks(thread)
    total = sum(n for n, _ in st)
    addrs = {int(f, 16) for _, fr in st[:top] for f in fr if NATIVE.fullmatch(f)}
    names = resolver(profile["libs"], debug_dir)(addrs)
    print("GeckoMain samples: %d, distinct stacks: %d" % (total, len(st)))
    for n, fr in st[:top]:
        print("\n== %d samples (%.0f%%)" % (n, 100.0 * n / total))
        for f in fr[:40]:
            print("   ", names.get(int(f, 16), f) if NATIVE.fullmatch(f) else f)


if __name__ == "__main__":
    main()
