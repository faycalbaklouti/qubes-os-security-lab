#!/usr/bin/python3
# usage: check_warns.py LOGDIR, or check_warns.py --selftest
# Counts the gnttab_handle_deferred() warnings in LOGDIR/*/dmesg.txt, the
# value in RAX and the context the timer handler interrupted, separately for
# the one-minute trials and the preliminary runs. A record runs from its
# WARNING line to its own "end trace" line. It is complete only with a call
# trace, that end line and closed <IRQ> or <TASK> sections; otherwise, or when
# its context contradicts itself, its context counts as unknown.
import collections
import os
import re
import sys

GROUPS = (
    ("one-minute trials", re.compile(r"(b618|c618|c739|cfix)-\d+$")),
    ("preliminary runs", re.compile(r"(smoke\d+|tune16k)$")),
)
RETURN_THUNKS = ("its_return_thunk", "__x86_return_thunk", "srso_return_thunk", "retbleed_return_thunk")


def records(lines):
    heads = [i for i, line in enumerate(lines) if "WARNING:" in line]
    for n, head in enumerate(heads):
        stop = heads[n + 1] if n + 1 < len(heads) else len(lines)
        end = next((k for k in range(head, stop) if "---[ end trace" in lines[k]), None)
        yield lines[head:stop if end is None else end + 1]


def has(record, marker):
    return any(marker in line for line in record)


def complete(record):
    return (has(record, "Call Trace:") and has(record, "---[ end trace") and (has(record, "</IRQ>") or has(record, "</TASK>"))
            and has(record, "<IRQ>") == has(record, "</IRQ>") and has(record, "<TASK>") == has(record, "</TASK>"))


def rip_after(lines):
    return next((line.split("RIP: 0010:", 1)[1].split()[0] for line in lines if "RIP: 0010:" in line), "")


def context(record):
    trace = next((k for k, line in enumerate(record) if "Call Trace:" in line), None)
    if trace is None:
        return "unknown: no call trace"
    body = record[trace:]
    if any("<IRQ>" in line for line in body):
        close = next((k for k, line in enumerate(body) if "</IRQ>" in line), None)
        if close is None:
            return "unknown: <IRQ> section not closed"
        task = body[close:]
        rip = rip_after(task)
        if not any("gnttab_add_deferred+" in line for line in task):
            return "<IRQ> on top of another task"
        if rip.startswith("_raw_spin_unlock_irqrestore"):
            return "<IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore"
        if rip.startswith(RETURN_THUNKS):
            return "<IRQ> on gnttab_add_deferred, in the return thunk after the unlock"
        if rip.startswith("gnttab_add_deferred+"):
            return "<IRQ> on gnttab_add_deferred, in it at " + rip
        return "<IRQ> on gnttab_add_deferred, other RIP: " + (rip or "none")
    entry = next((k for k, line in enumerate(body) if "asm_sysvec_" in line), None)
    if entry is None:
        return "unknown: no <IRQ> section"
    first_rip = next((line for line in body[entry:] if "RIP: " in line), "")
    if "RIP: 0033:" in first_rip and has(body, "</TASK>"):
        return "interrupt taken from user mode"
    return "unknown: kernel RIP after the interrupt entry, but no <IRQ> section"


def handler_rax(record):
    trace = next((k for k, line in enumerate(record) if "Call Trace:" in line), None)
    lines = record[:trace] if trace is not None else []
    return next((line.split("RAX:", 1)[1].split()[0] for line in lines if "RAX:" in line), None)


def count(paths):
    total = whole = minus_one = 0
    offsets, where, others = collections.Counter(), collections.Counter(), collections.Counter()
    for path in paths:
        with open(path, errors="replace") as f:
            lines = f.read().splitlines()
        for record in records(lines):
            head = record[0]
            if "gnttab_handle_deferred" not in head:
                others[head.split("WARNING:", 1)[1].strip()[:80]] += 1
                continue
            total += 1
            whole += complete(record)
            minus_one += handler_rax(record) == "ffffffffffffffff"
            offsets[re.search(r"gnttab_handle_deferred\+0x[0-9a-f]+/0x[0-9a-f]+", head).group(0)] += 1
            where[context(record)] += 1
    return total, whole, minus_one, offsets, where, others


def selftest():
    irq = ["WARNING: drivers/xen/grant-table.c:546 at gnttab_handle_deferred+0x2db/0x310, CPU#0: python3/1",
           "RIP: 0010:gnttab_handle_deferred+0x2db/0x310", "RAX: ffffffffffffffff RBX: 0", "Call Trace:", " <IRQ>",
           " call_timer_fn+0x28/0x120", " sysvec_xen_hvm_callback+0x71/0x90", " </IRQ>", " <TASK>",
           " asm_sysvec_xen_hvm_callback+0x1a/0x20", "RIP: 0010:_raw_spin_unlock_irqrestore+0x1c/0x40",
           "RAX: 0000000000000001 RBX: 0", " gnttab_add_deferred+0x100/0x2b0", "RIP: 0033:0x7d5d692f92fd", " </TASK>",
           "---[ end trace 0 ]---"]
    user = irq[:4] + [" <TASK>", " call_timer_fn+0x2a/0x120", " asm_sysvec_xen_hvm_callback+0x1a/0x20",
                      "RIP: 0033:0x7a7a7a21cab7", " </TASK>", "---[ end trace 0 ]---"]
    cut = irq[:6]
    no_trace = irq[:3] + ["---[ end trace 0 ]---"]
    task_rax_only = [irq[0], irq[1], "Call Trace:", "RAX: ffffffffffffffff RBX: 0", "---[ end trace 0 ]---"]
    irq_markers_removed = [line for line in irq if line.strip() not in ("<IRQ>", "</IRQ>")]
    cases = [
        (irq, "<IRQ> on gnttab_add_deferred, in _raw_spin_unlock_irqrestore", True, "ffffffffffffffff"),
        (user, "interrupt taken from user mode", True, "ffffffffffffffff"),
        (cut, "unknown: <IRQ> section not closed", False, "ffffffffffffffff"),
        (no_trace, "unknown: no call trace", False, None),
        (task_rax_only, "unknown: no <IRQ> section", False, None),
        (irq_markers_removed, "unknown: kernel RIP after the interrupt entry, but no <IRQ> section", True, "ffffffffffffffff"),
    ]
    for lines, where, whole, rax in cases:
        [record] = list(records(lines))
        assert (context(record), complete(record), handler_rax(record)) == (where, whole, rax), (where, context(record))
    adjacent = list(records(irq[:1] + irq[:1] + irq[1:]))
    assert len(adjacent) == 2 and not complete(adjacent[0]) and complete(adjacent[1])
    print("selftest ok")


def main():
    if sys.argv[1] == "--selftest":
        return selftest()
    root = sys.argv[1]
    found = False
    for title, pattern in GROUPS:
        paths = [os.path.join(root, n, "dmesg.txt") for n in sorted(os.listdir(root))
                 if pattern.match(n) and os.path.isfile(os.path.join(root, n, "dmesg.txt"))]
        found = found or bool(paths)
        total, complete, minus_one, offsets, where, others = count(paths)
        print("%s: %d warnings, %d complete records, RAX = -1 in %d" % (title, total, complete, minus_one))
        for key, value in sorted(offsets.items()):
            print("  offset %s: %d" % (key, value))
        for key, value in sorted(where.items()):
            print("  %s: %d" % (key, value))
        for key, value in sorted(others.items()):
            print("  other warning %s: %d" % (key, value))
    if not found:
        sys.exit("no dmesg.txt in " + root)


if __name__ == "__main__":
    main()
