#!/usr/bin/python3
import re, sys

KINDS = ("ok", "b77", "b78", "syn", "ok6", "b6")


def rows(path):
    for line in open(path, errors="replace"):
        f = line.split()
        if len(f) < 4 or f[2] not in ("udp4", "udp6", "tcpsyn4"):
            continue
        t, vif, proto = float(f[0]), f[1], f[2]
        kind = "syn" if proto == "tcpsyn4" else (f[6] if len(f) > 6 else "?")
        yield t, vif, kind, (f[5] if proto != "tcpsyn4" and len(f) > 5 else None)


def window(path, t0, t1):
    c = dict.fromkeys(KINDS, 0)
    vifs, ids, first, last = set(), set(), None, None
    blocked_via = {}
    for t, vif, kind, sender in rows(path):
        if t0 <= t <= t1 and kind in c:
            c[kind] += 1
            vifs.add(vif)
            if sender:
                ids.add(sender)
            if kind in ("b77", "b78", "syn", "b6"):
                first = t if first is None else first
                last = t
                blocked_via[vif] = blocked_via.get(vif, 0) + 1
    out = " ".join("%s=%d" % (k, c[k]) for k in KINDS)
    out += " vifs=%s senders=%d" % (",".join(sorted(vifs)) or "-", len(ids))
    if first is not None:
        out += " blocked_from=+%.2fs blocked_to=+%.2fs span=%.2fs" % (first - t0, last - t0, last - first)
        out += " blocked_via=" + ",".join("%s:%d" % kv for kv in sorted(blocked_via.items()))
    return out


def expect(want, got):
    vals = dict(m.groups() for m in re.finditer(r"(\w+)=(\d+)", got))
    for cond in want.split():
        m = re.fullmatch(r"(\w+)(=|>)(\d+)", cond)
        k, op, n = m.group(1), m.group(2), int(m.group(3))
        v = int(vals.get(k, -1))
        if (op == "=" and v != n) or (op == ">" and not v > n):
            return False
    return True


if sys.argv[1] == "window":
    print(window(sys.argv[2], float(sys.argv[3]), float(sys.argv[4])))
elif sys.argv[1] == "expect":
    sys.exit(0 if expect(sys.argv[2], sys.argv[3]) else 1)
elif sys.argv[1] == "scenarios":
    marks = {}
    for line in open(sys.argv[3]):
        f = line.split(None, 3)
        if len(f) == 4 and f[2] in ("BEGIN", "END"):
            marks.setdefault(f[3].strip(), {})[f[2]] = float(f[0])
    for name, m in marks.items():
        if "BEGIN" in m and "END" in m:
            print("%-28s %s" % (name, window(sys.argv[2], m["BEGIN"], m["END"])))
