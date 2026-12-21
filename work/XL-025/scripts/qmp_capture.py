#!/usr/bin/env python3
import bisect, json, os, re, socket, sys

sock_path = sys.argv[1]
sym_map_path = sys.argv[2] if len(sys.argv) > 2 else None

syms_addr = []
syms_name = []
if sym_map_path and os.path.exists(sym_map_path):
    with open(sym_map_path) as f:
        for line in f:
            parts = line.strip().split()
            if len(parts) >= 3:
                try:
                    addr = int(parts[0], 16)
                except ValueError:
                    continue
                syms_addr.append(addr)
                syms_name.append(parts[2])

def resolve(addr):
    if not syms_addr:
        return ""
    idx = bisect.bisect_right(syms_addr, addr) - 1
    if idx < 0:
        return ""
    off = addr - syms_addr[idx]
    if off > 0x20000:
        return ""
    return f"{syms_name[idx]}+{hex(off)}"

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(sock_path)
f = s.makefile("rwb", buffering=0)

def recv_json():
    while True:
        line = f.readline()
        if not line:
            return None
        obj = json.loads(line.decode("utf-8", errors="replace"))
        if "event" not in obj:
            return obj

def hmp(cmd):
    f.write((json.dumps({"execute": "human-monitor-command", "arguments": {"command-line": cmd}}) + "\n").encode("utf-8"))
    r = recv_json()
    return r.get("return", "")

recv_json()
f.write((json.dumps({"execute": "qmp_capabilities"}) + "\n").encode("utf-8"))
recv_json()

regs = hmp("info registers -a")
print("=== HMP: info registers -a ===")
print(regs)

cur_cpu = None
cpu_info = {}
for line in regs.splitlines():
    m = re.match(r"CPU#(\d+)", line)
    if m:
        cur_cpu = int(m.group(1))
        cpu_info[cur_cpu] = {}
    if cur_cpu is not None:
        for key in ("RIP", "RFL", "RDX", "RAX", "RSI", "RDI", "RSP", "R09"):
            km = re.search(rf"\b{key}=([0-9a-fA-F]+)", line)
            if km:
                cpu_info[cur_cpu][key] = int(km.group(1), 16)

print("=== SYMBOLIZED CPU SUMMARY ===")
for cpu in sorted(cpu_info):
    info = cpu_info[cpu]
    rip = info.get("RIP", 0)
    rfl = info.get("RFL", 0)
    rdx = info.get("RDX", 0)
    rsp = info.get("RSP", 0)
    r9 = info.get("R09", 0)
    if_bit = (rfl >> 9) & 1
    print(f"CPU#{cpu}: RIP=0x{rip:016x} ({resolve(rip)}) RFL=0x{rfl:08x} (IF={if_bit}) RDX=0x{rdx:016x} R9=0x{r9:016x} RSP=0x{rsp:016x}")
    if rsp >= 0xffff800000000000:
        hmp(f"cpu {cpu}")
        stk = hmp(f"x /24gx 0x{rsp:x}")
        print(f"--- CPU#{cpu} stack (x /24gx 0x{rsp:x}) ---")
        print(stk.strip())
        frames = []
        for wm in re.findall(r"0x([0-9a-fA-F]{16})", stk):
            val = int(wm, 16)
            if 0xffff82d040200000 <= val < 0xffff82d040500000:
                sym = resolve(val)
                if sym:
                    frames.append(f"0x{val:016x} {sym}")
        if frames:
            print(f"--- CPU#{cpu} symbolized Xen stack frames ---")
            for fr in frames:
                print("  " + fr)

s.close()
