#!/usr/bin/env python3
"""Correlate H10-01 kprobe events and stack traces."""
import re
import sys
from collections import Counter

path = sys.argv[1]
release = []
unbind = []
ports = []
binds = []
acks = []
allocs = []
callers = Counter()
pending = {}
last_cpu = None
time_re = re.compile(r"\s(\d+\.\d+):")
cpu_re = re.compile(r"\[(\d+)\]")

def caller_from_stack(stack):
    seen_kmalloc = False
    for frame in stack:
        if "__kmalloc_noprof" in frame:
            seen_kmalloc = True
            continue
        if seen_kmalloc:
            return frame
    return stack[0] if stack else "unknown"

with open(path, errors="replace") as fp:
    for line in fp:
        tm = time_re.search(line)
        cm = cpu_re.search(line)
        if cm:
            last_cpu = cm.group(1)
        cpu = last_cpu if last_cpu is not None else "unknown"
        timestamp = float(tm.group(1)) if tm else 0.0
        if "h09h10_bind_local:" in line:
            lm = re.search(r"local=(?:0x)?([0-9a-fA-F]+)", line)
            dm = re.search(r"dev=(?:0x)?([0-9a-fA-F]+)", line)
            if lm and dm:
                binds.append((timestamp, int(lm.group(1), 16), int(dm.group(1), 16), line.rstrip()))
        elif "h09h10_ack:" in line:
            m = re.search(r"irq=(?:0x)?([0-9a-fA-F]+)", line)
            if m:
                acks.append((timestamp, int(m.group(1), 16), line.rstrip()))
        elif "h09h10_release:" in line:
            m = re.search(r"dev=(?:0x)?([0-9a-fA-F]+)", line)
            if m:
                dev = int(m.group(1), 16)
                release.append((timestamp, dev - 0x50, dev, cpu, line.rstrip()))
        elif "h09h10_unbind:" in line:
            m = re.search(r"xendev=(?:0x)?([0-9a-fA-F]+)", line)
            im = re.search(r"irq=(?:0x)?([0-9a-fA-F]+)", line)
            lm = re.search(r"local=(?:0x)?([0-9a-fA-F]+)", line)
            if m and im:
                local = int(lm.group(1), 16) if lm else -1
                unbind.append((timestamp, int(m.group(1), 16), int(im.group(1), 16), local, line.rstrip()))
        elif "h09h10_port:" in line:
            ports.append((timestamp, line.rstrip()))
        elif "h09h10_alloc_entry:" in line:
            sm = re.search(r"size=(?:0x)?([0-9a-fA-F]+)", line)
            if sm:
                size = int(sm.group(1), 16)
                pending[cpu] = {"ts": timestamp, "size": size, "stack": []}
        elif "h09h10_alloc_ret:" in line:
            m = re.search(r"ret=(?:0x)?([0-9a-fA-F]+)", line)
            if m and cpu in pending:
                ptr = int(m.group(1), 16)
                entry = pending.pop(cpu)
                stack = entry["stack"]
                caller = caller_from_stack(stack)
                callers[(caller, entry["size"])] += 1
                allocs.append((timestamp, ptr, caller, entry["size"], entry["ts"], cpu, stack))
        elif "=>" in line and cpu in pending:
            frame = line.split("=>", 1)[1].strip()
            if frame:
                pending[cpu]["stack"].append(frame)

if len(sys.argv) > 2:
    with open(sys.argv[2], errors="replace") as fp:
        for line in fp:
            if "h09h10_bind_local:" not in line:
                continue
            tm = time_re.search(line)
            timestamp = float(tm.group(1)) if tm else 0.0
            lm = re.search(r"local=(?:0x)?([0-9a-fA-F]+)", line)
            dm = re.search(r"dev=(?:0x)?([0-9a-fA-F]+)", line)
            if lm and dm:
                binds.append((timestamp, int(lm.group(1), 16), int(dm.group(1), 16), line.rstrip()))

print("H10_TRACE_SUMMARY")
print(f"release_events={len(release)} kmalloc_1k_events={len(allocs)} "
      f"unbind_events={len(unbind)} bind_events={len(binds)} ack_events={len(acks)} "
      f"unmatched_entries={len(pending)}")
for timestamp, xendev, dev, release_cpu, line in release:
    print(f"TARGET_RELEASE ts={timestamp:.6f} cpu={release_cpu} dev=0x{dev:x} xendev=0x{xendev:x}")
    print(line)
    hits = [(ts, irq, local, text) for ts, ptr, irq, local, text in unbind
            if ts >= timestamp and ptr == xendev]
    print(f"DOM0_LOCAL_PORTS_FROM_UNBIND count={len(hits)}")
    for _, _, local, _ in hits:
        print(f"  local_port={local}")
    print(f"W2_POINTER_MATCHES count={len(hits)}")
    target_irqs = set()
    for _, irq, _, text in hits[:8]:
        target_irqs.add(irq)
        print(text)
    target_acks = [(ts, irq, text) for ts, irq, text in acks
                   if ts >= timestamp and irq in target_irqs]
    print(f"POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS count={len(target_acks)}")
    for _, _, text in target_acks[:8]:
        print(text)
    reclaims = [(ts, caller, size, entry_ts, stack)
                for ts, ptr, caller, size, entry_ts, cpu, stack in allocs
                if ptr == xendev and ts >= timestamp]
    print(f"RECLAIMS_OF_FREED_ADDRESS count={len(reclaims)}")
    for ts, caller, size, entry_ts, stack in reclaims[:16]:
        effect = "LIVE_RANGE" if size >= 968 else "PADDING_ONLY"
        print(f"RECLAIM_EFFECT {effect} requested_size={size} "
              f"alloc_ts={ts:.6f} entry_ts={entry_ts:.6f}")
        for frame in stack[:10]:
            print(f"  => {frame}")
    same_cpu = [(caller, size) for ts, ptr, caller, size, entry_ts, cpu, stack in allocs
                if ts >= timestamp and cpu == release_cpu]
    print(f"POST_FREE_SAME_CPU_1K_ALLOCS count={len(same_cpu)}")
    for (caller, size), count in Counter(same_cpu).most_common(12):
        print(f"  {count:6d} size={size:4d} {caller}")
print("TOP_1K_ALLOCATION_CALLERS")
for (caller, size), count in callers.most_common(30):
    print(f"{count:8d} size={size:4d} {caller}")
print("END_H10_TRACE_SUMMARY")
