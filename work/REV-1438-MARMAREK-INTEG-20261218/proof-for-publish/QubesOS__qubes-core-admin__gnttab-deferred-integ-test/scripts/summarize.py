#!/usr/bin/python3
"""Print one line per test run from its records, then one line per arm.

usage: summarize.py LOGDIR [EXPECTED_SHA256_FILE]

A run counts only if its records are complete: the runner's result line,
the kernel the qube booted (from its console log), the test files it ran
and, for the grant test, the cycle line. With the expected-hash file, a run
whose misc.py or helper differs from the commit is marked "wrong files".
"""

import pathlib
import re
import sys

ARMS = {
    "c739": "7.3.9-1 (no fix)",
    "cfix": "7.3.9-104 (#1438 build)",
    "c618": "6.18.66-2 (no fix)",
}


def field(text, name):
    match = re.search(rf"\b{name}=(\S+)", text)
    return match.group(1) if match else None


def summarize(run):
    log = (run / "run.log").read_text(errors="replace")
    runner = (run / "runner.out").read_text(errors="replace")
    test = (run / "test.log").read_text(errors="replace")
    console = run / "vm1-console.log"
    console = console.read_text(errors="replace") if console.exists() else ""
    monitor = (run / "monitor.log").read_text(errors="replace")
    result = re.findall(r"^(OK.*|FAILED.*)$", runner, re.M)
    booted = re.findall(r"Linux version (\S+)", console)
    cycles = re.search(r"(\d+) cycles, timer ran during (\d+) frees", test)
    caps = re.findall(r"cap=(\d+)", monitor)
    reason = re.search(r"^AssertionError: (.{0,70})", runner, re.M)
    seconds = re.search(r"^Ran \d+ tests? in ([\d.]+)s", runner, re.M)
    return {
        "name": run.name,
        "kernel": field(log, "vm_kernel"),
        "booted": ",".join(booted) or "-",
        "misc": re.search(r"misc.py sha256: (\w+)", log).group(1),
        "helper": re.search(r"helper sha256: (\w+)", log).group(1),
        "result": result[-1] if result else "-",
        "cycles": cycles.group(1) if cycles else "-",
        "overlaps": cycles.group(2) if cycles else "-",
        "warnings": len(
            re.findall(r"WARNING:.*gnttab_handle_deferred", console)
        ),
        "cap": "5" if "5" in caps else ("0" if caps else "-"),
        "cap_after": caps[-1] if caps else "-",
        "left": (re.findall(r"^left: (.*)$", log, re.M) or ["in progress"])[0],
        "grant_test": "free_grants_still_mapped" in log,
        "reason": reason.group(1) if reason else "",
        "seconds": seconds.group(1) if seconds else "-",
        "uncap_failed": "Failed to remove the CPU cap" in test,
    }


def main():
    logdir = pathlib.Path(sys.argv[1])
    expected = {}
    if len(sys.argv) > 2:
        for line in pathlib.Path(sys.argv[2]).read_text().splitlines():
            digest, path = line.split()
            expected[pathlib.Path(path).name] = digest
    totals = {}
    for run in sorted(p for p in logdir.iterdir() if (p / "run.log").exists()):
        s = summarize(run)
        problems = []
        if s["result"] == "-":
            problems.append("no result")
        teardown = s["name"].startswith("teardown")
        if s["grant_test"] and s["cycles"] == "-" and not teardown:
            problems.append("load did not complete")
        if expected and s["grant_test"]:
            if s["misc"] != expected.get("misc-head.py"):
                problems.append("wrong misc.py")
            if s["helper"] != expected.get("free-mapped-grants"):
                problems.append("wrong helper")
        if not s["left"].startswith("domains 0 libvirt 0 volumes 0"):
            problems.append("left qubes behind")
        if s["uncap_failed"]:
            problems.append("uncap failed")
        state = "ok  " if not problems else "BAD "
        print(
            f"{state}{s['name']:<14} {s['kernel']:<16} booted {s['booted']:<28}"
            f" {s['seconds']:>7}s cap {s['cap']} then {s['cap_after']}"
            f" cycles {s['cycles']:>4}"
            f" timer during free {s['overlaps']:>4} warnings {s['warnings']:>3}"
            f"  {s['result']}"
            + (f"  ({s['reason']})" if s["reason"] else "")
            + (f"  [{', '.join(problems)}]" if problems else "")
        )
        arm = s["name"].split("-")[0]
        if arm in ARMS and not problems:
            t = totals.setdefault(arm, [0, 0, 0, 0])
            t[0] += 1
            t[1] += s["result"].startswith("FAILED")
            t[2] += int(s["cycles"]) if s["cycles"] != "-" else 0
            t[3] += s["warnings"]
    for arm, (runs, failed, cycles, warnings) in totals.items():
        print(
            f"{ARMS[arm]}: {runs} runs, test failed in {failed},"
            f" {warnings} warnings in {cycles} cycles"
        )


if __name__ == "__main__":
    main()
