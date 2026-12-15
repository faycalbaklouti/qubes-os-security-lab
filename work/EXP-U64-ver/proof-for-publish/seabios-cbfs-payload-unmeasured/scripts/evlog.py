#!/usr/bin/env python3
import hashlib, re, struct, sys, pathlib

ALG = {0x0004: ("sha1", 20), 0x000B: ("sha256", 32), 0x000C: ("sha384", 48), 0x000D: ("sha512", 64)}
TYPES = {0x00000001: "EV_POST_CODE", 0x00000003: "EV_NO_ACTION", 0x00000004: "EV_SEPARATOR",
         0x00000005: "EV_ACTION", 0x00000006: "EV_EVENT_TAG", 0x00000007: "EV_S_CRTM_CONTENTS",
         0x0000000D: "EV_IPL", 0x0000000E: "EV_IPL_PARTITION_DATA"}


def log_bytes(serial):
    text = serial.read_bytes().decode("latin-1").replace("\r", "")
    m = re.search(r"EVLOG-BEGIN\n(.*?)EVLOG-END", text, re.S)
    return bytes(int(h, 16) for h in m.group(1).split()) if m else b""


def parse(b):
    pcr, etype = struct.unpack_from("<II", b, 0)
    size = struct.unpack_from("<I", b, 28)[0]
    spec = b[32:32 + size]
    nalg = struct.unpack_from("<I", spec, 24)[0]
    sizes = {}
    for i in range(nalg):
        alg, sz = struct.unpack_from("<HH", spec, 28 + 4 * i)
        sizes[alg] = sz
    events = [(pcr, TYPES.get(etype, hex(etype)), "-", spec[:15].rstrip(b"\0").decode("latin-1"))]
    off = 32 + size
    while off + 12 <= len(b):
        pcr, etype, count = struct.unpack_from("<III", b, off)
        if etype == 0 and count == 0:
            break
        off += 12
        digests = {}
        for _ in range(count):
            alg = struct.unpack_from("<H", b, off)[0]
            sz = sizes[alg]
            digests[ALG.get(alg, (hex(alg), sz))[0]] = b[off + 2:off + 2 + sz].hex()
            off += 2 + sz
        esize = struct.unpack_from("<I", b, off)[0]
        data = b[off + 4:off + 4 + esize]
        off += 4 + esize
        shown = data.decode("latin-1") if data and all(32 <= c < 127 for c in data.rstrip(b"\0")) else data[:16].hex()
        events.append((pcr, TYPES.get(etype, hex(etype)), digests.get("sha256", "-"), shown.rstrip("\0")))
    return events


def replay(events):
    pcrs = {}
    for pcr, etype, dig, _ in events:
        if etype == "EV_NO_ACTION" or dig == "-":
            continue
        pcrs[pcr] = hashlib.sha256(bytes.fromhex(pcrs.get(pcr, "00" * 32)) + bytes.fromhex(dig)).hexdigest()
    return pcrs


runs = pathlib.Path(sys.argv[1])
logs = {}
for name in sys.argv[2:]:
    ev = parse(log_bytes(runs / name / "serial.log"))
    logs[name] = ev
    live = {int(m.group(1)): m.group(2).lower() for m in re.finditer(r"PCR-sha256-(\d+)=([0-9A-F]{64})", (runs / name / "pcrs.txt").read_text())}
    rep = replay(ev)
    print(f"== {name}: {len(ev)} events in the log the kernel exposes (written by SeaBIOS)")
    for pcr, etype, dig, shown in ev:
        print(f"   PCR{pcr:<2} {etype:<22} {dig[:16]:<16} {shown[:60]}")
    print("   replay of this log vs live PCR (PCRs the log touches): " +
          ", ".join(f"PCR{p} {'match' if rep[p] == live[p] else 'differs'}" for p in sorted(rep)))
names = sys.argv[2:]
for a, b in zip(names[::2], names[1::2]):
    same = [e[:3] for e in logs[a]] == [e[:3] for e in logs[b]]
    print(f"{a} vs {b}: event lists identical (pcr, type, sha256) = {same}")
