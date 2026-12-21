#!/usr/bin/env python3
import struct, sys

p = sys.argv[1]
data = open(p, "rb").read()
magic, tpc = struct.unpack_from("<QQ", data, 0)
off = 16
core_val = struct.unpack_from("<64Q", data, off); off += 64 * 8
rd_cnt = struct.unpack_from("<128Q", data, off); off += 128 * 8
wr_cnt = struct.unpack_from("<128Q", data, off); off += 128 * 8
wr_set = struct.unpack_from("<128Q", data, off); off += 128 * 8
wr_clr = struct.unpack_from("<128Q", data, off); off += 128 * 8
last_vcpu = struct.unpack_from("<64Q", data, off); off += 64 * 8
last_val = struct.unpack_from("<64Q", data, off); off += 64 * 8
gp_cnt = struct.unpack_from("<Q", data, off)[0]

print(f"magic={hex(magic)} threads_per_core={tpc} unknown_msr_gp={gp_cnt}")
for c in range(2):
    v = core_val[c]
    print(f"core{c}: LS_CFG={hex(v)} bit10={(v>>10)&1} last_wr_vcpu={last_vcpu[c]} last_wr_val={hex(last_val[c])}")
for u in range(4):
    print(f"vcpu{u}: rd={rd_cnt[u]} wr={wr_cnt[u]} set={wr_set[u]} clr={wr_clr[u]}")
