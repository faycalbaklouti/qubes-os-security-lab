import subprocess
import sys

syms_path = sys.argv[1]
label = sys.argv[2]

print(f"===== DISASSEMBLY CHECK: {label} ({syms_path}) =====")
print(subprocess.check_output(["readelf", "-p", ".comment", syms_path], text=True))

out = subprocess.check_output(
    ["objdump", "-d", "-l", "--disassemble=x86_emulate", syms_path],
    text=True,
)
lines = out.splitlines()

print("--- x86_emulate prologue & local dst/stub zero-init ---")
for ln in lines[:95]:
    print(ln)

if "4.22" in syms_path:
    line_tags = [
        "x86_emulate.c:1272", "x86_emulate.c:1275",
        "x86_emulate.c:1452", "x86_emulate.c:1504", "x86_emulate.c:1505",
        "x86_emulate.c:1506", "x86_emulate.c:1507",
        "x86_emulate.c:7208", "x86_emulate.c:7209", "x86_emulate.c:7212",
        "x86_emulate.c:8311", "x86_emulate.c:8312", "x86_emulate.c:8313",
        "x86_emulate.c:8379", "x86_emulate.c:8387", "x86_emulate.c:8391",
        "x86_emulate.c:8392",
    ]
else:
    line_tags = [
        "x86_emulate.c:1268", "x86_emulate.c:1271",
        "x86_emulate.c:1449", "x86_emulate.c:1499", "x86_emulate.c:1500",
        "x86_emulate.c:1501", "x86_emulate.c:1502",
        "x86_emulate.c:7313", "x86_emulate.c:7314", "x86_emulate.c:7317",
        "x86_emulate.c:8397", "x86_emulate.c:8398", "x86_emulate.c:8399",
        "x86_emulate.c:8473", "x86_emulate.c:8476", "x86_emulate.c:8477",
    ]

print("\n--- x86_emulate key source lines ---")
for i, ln in enumerate(lines):
    if "x86_emulate.c:" in ln and any(t in ln for t in line_tags):
        print(ln)
        for j in range(i + 1, min(len(lines), i + 10)):
            if "/" in lines[j] and ":" in lines[j] and not lines[j].startswith(" "):
                break
            print("  " + lines[j])

if "4.22" in syms_path:
    print("\n--- x86_emul_rmw (rmw_cmpccxadd & emulation_stub_failure) ---")
    rmw = subprocess.check_output(
        ["objdump", "-d", "-l", "--disassemble=x86_emul_rmw", syms_path],
        text=True,
    ).splitlines()
    for i, ln in enumerate(rmw):
        if any(k in ln for k in ["8490", "8505", "8511", "8514", "8615", "8616", "get_stub", "unmap_domain_page"]):
            for j in range(max(0, i - 1), min(len(rmw), i + 8)):
                print("  " + rmw[j])
            print("  ...")

print("\n--- x86emul_fpu tail (done vs emulation_stub_failure) ---")
fpu = subprocess.check_output(
    ["objdump", "-d", "-l", "--disassemble=x86emul_fpu", syms_path],
    text=True,
).splitlines()
for ln in fpu[-45:]:
    print(ln)

print("\n--- vsprintf pointer() raw hex (%ph) ---")
ptr = subprocess.check_output(
    ["objdump", "-d", "-l", "--disassemble=pointer", syms_path],
    text=True,
).splitlines()
for i, ln in enumerate(ptr):
    if "vsprintf.c:337" in ln or "vsprintf.c:377" in ln or "vsprintf.c:375" in ln:
        for j in range(i, min(len(ptr), i + 12)):
            print("  " + ptr[j])

for sym in [
    "x86_insn_is_mem_access",
    "set_legacy_ssbd",
    "amd_init_ssbd",
    "core_set_legacy_ssbd",
    "init_amd",
    "init_hygon",
    "cpu_up_helper",
]:
    print(f"\n--- {sym} ---")
    d = subprocess.check_output(
        ["objdump", "-d", "-l", f"--disassemble={sym}", syms_path],
        text=True,
    ).splitlines()
    if sym == "init_amd":
        for i, ln in enumerate(d):
            if "amd_init_ssbd" in ln or "amd_get_topology" in ln:
                for j in range(max(0, i - 3), min(len(d), i + 4)):
                    print("  " + d[j])
    else:
        for ln in d[:85]:
            print(ln)
