#!/usr/bin/env python3
"""qemu-fuzz: one table row per reproducer run (results/f01, results/f02): exit status, the value of
every 'inb' read in order, and the decisive event (assertion, sanitizer report, hang + stack)."""
import glob, os, re, sys
R = sys.argv[1]
rows = []
for f in sorted(glob.glob(os.path.join(R, "f0*", "*.txt"))):
    name = os.path.basename(f)[:-4]
    script, variant = name.split(".on-")
    vals, pending, event, stack, rc = [], False, "", [], "?"
    for line in open(f, errors="replace"):
        if re.search(r"(^|\] )> inb ", line):
            pending = True
        else:
            mm = re.search(r"  < OK ?(\S*)", line)
            if pending and mm:
                vals.append(mm.group(1) or "OK"); pending = False
        m = re.search(r"Assertion .{0,80} failed", line)
        if m and not event:
            event = m.group(0)
        m = re.search(r"no reply within \d+ s to command \d+ \(([^)]*)\)", line)
        if m and not event:
            event = "HANG: no reply to '" + m.group(1) + "'"
        m = re.search(r"ERROR: (\w+Sanitizer): ([\w-]+)", line)
        if m and not event:
            event = m.group(1) + " " + m.group(2)
        if "processing error - resetting ehci HC" in line and not event:
            event = "guest error -> EHCI controller reset"
        m = re.match(r"\s+#\d+\s+0x[0-9a-f]+ in (\w+) ", line)
        if m and m.group(1) in ("bdrv_aio_cancel", "ide_bus_reset", "ide_cancel_dma_sync", "usb_ep_get", "ehci_execute", "qemu_system_reset") and m.group(1) not in stack:
            stack.append(m.group(1))
        m = re.match(r"# exit status (\d+)", line)
        if m:
            rc = m.group(1)
    rows.append((script, variant, rc, " ".join(vals), event, " <- ".join(stack)))
print("| script | build | exit | inb values in order | decisive event | stack (gdb/ASan) |")
print("|---|---|---|---|---|---|")
for r in rows:
    print("| " + " | ".join(x if x else "-" for x in r) + " |")
