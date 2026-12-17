#!/usr/bin/env python3
"""Collect the decisive lines of every Bochs run into one file.

For each run: the Xen command line, the event-delivery and speculative
mitigation boot lines, the verifier tests' VER lines, the test result or the
assertion/panic, and, for the MSR counter, the MSR_SPEC_CTRL (0x48) and
MSR_PRED_CMD (0x49) write counts between the test's markers.
"""
import pathlib
import re
import sys

runs = pathlib.Path(sys.argv[1])
out = []

BOOT = re.compile(r"Using (FRED|IDT) event delivery|Xen settings:|Support for PV VMs:|"
                  r"XPTI \(64-bit PV only\)|Hardware hints:|Xen version")
KEEP = re.compile(r"^VER |Test result:|Assertion '.*' failed|Panic on CPU|FATAL|Fail:|Error:|"
                  r"Skip:|Warning:")
COUNT = re.compile(r"^spec_ctrl=(\d+) pred_cmd=(\d+) \| (.*)$")


def marker_deltas(log):
    seen = {}
    for line in log.read_text(errors="replace").splitlines():
        m = COUNT.match(line)
        if not m:
            continue
        sc, pc, text = int(m.group(1)), int(m.group(2)), m.group(3)
        for mark in ("MARK-HC-BEGIN", "MARK-HC-END", "MARK-UD-BEGIN", "MARK-UD-END"):
            if mark in text and mark not in seen:
                seen[mark] = (sc, pc)
    res = []
    for name, b, e in (("hypercalls", "MARK-HC-BEGIN", "MARK-HC-END"),
                       ("user #UD", "MARK-UD-BEGIN", "MARK-UD-END")):
        if b in seen and e in seen:
            res.append(f"  MSR writes during {name}: MSR_SPEC_CTRL +{seen[e][0] - seen[b][0]}, "
                       f"MSR_PRED_CMD +{seen[e][1] - seen[b][1]}")
    return res


for r in sorted(p for p in runs.iterdir() if p.is_dir()):
    serial = r / "serial.log"
    meta = r / "meta.txt"
    out.append(f"=== {r.name}")
    if meta.exists():
        for line in meta.read_text().splitlines():
            if line.startswith(("xen_arm", "xtf_test", "cmdline", "end")):
                out.append(f"  {line}")
    if serial.exists():
        text = serial.read_text(errors="replace").splitlines()
        for line in text:
            core = re.sub(r"^\(XEN\) \[[^\]]*\] ", "", line).strip()
            if BOOT.search(line) or KEEP.search(core):
                out.append(f"  {core}")
    else:
        out.append("  (no serial.log)")
    counts = r / "msrcount.log"
    if counts.exists() and "spec-entry-count" in (meta.read_text() if meta.exists() else ""):
        out.extend(marker_deltas(counts))

pathlib.Path(sys.argv[2]).write_text("\n".join(out) + "\n")
print(f"wrote {sys.argv[2]} ({len(out)} lines)")
