#!/usr/bin/env python3
import subprocess, sys, pathlib, hashlib

syms_paths = sys.argv[1:]
for sp in syms_paths:
    p = pathlib.Path(sp)
    print("=" * 76)
    print(f"BINARY: {sp}")
    if not p.exists():
        print("MISSING")
        continue
    h = hashlib.sha256(p.read_bytes()).hexdigest()
    print(f"SHA256: {h}")

    nm = subprocess.check_output(["nm", "-n", sp], text=True)
    for line in nm.splitlines():
        parts = line.split()
        if len(parts) >= 3 and any(parts[2].startswith(k) for k in [
            "dm_op", "inject_event", "compat_dm_op", "alloc_heap_pages",
            "populate_physmap", "do_memory_op", "init_free_page_fields"
        ]):
            print("  SYM:", line)

    for sym in ["inject_event", "dm_op", "compat_dm_op"]:
        out = subprocess.check_output(["objdump", "-d", "--no-show-raw-insn", f"--disassemble={sym}", sp], text=True)
        raw_out = subprocess.check_output(["objdump", "-d", f"--disassemble={sym}", sp], text=True)
        lines = raw_out.splitlines()
        if len(lines) <= 5:
            continue
        print(f"\n--- {sym} ({len(lines)} lines) ---")
        if sym == "inject_event" or len(lines) < 160:
            print("\n".join(lines))
        else:
            shown = set()
            for idx, l in enumerate(lines):
                if any(k in l for k in ["cmpxchg", "sbb", "inject_event"]):
                    for j in range(max(0, idx - 22), min(len(lines), idx + 22)):
                        if j not in shown:
                            shown.add(j)
                            print(lines[j])
                    print("  ...")

    for sym in ["init_free_page_fields", "alloc_heap_pages", "populate_physmap", "do_memory_op"]:
        raw_out = subprocess.check_output(["objdump", "-d", f"--disassemble={sym}", sp], text=True)
        lines = raw_out.splitlines()
        if len(lines) <= 5:
            continue
        print(f"\n--- {sym} ({len(lines)} lines) ---")
        if len(lines) < 90:
            print("\n".join(lines))
        else:
            shown = set()
            for idx, l in enumerate(lines):
                if any(k in l for k in ["$0x40,", "0x10(", "0x14(", "filtered_flush", "tlbflush", "init_free_page"]):
                    for j in range(max(0, idx - 10), min(len(lines), idx + 12)):
                        if j not in shown:
                            shown.add(j)
                            print(lines[j])
                    print("  ...")
