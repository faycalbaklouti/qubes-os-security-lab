
import itertools, sys
side, sender_dir, recv_dir = sys.argv[1], sys.argv[2], sys.argv[3]
def serializer(tree):
    for name in [m for m in sys.modules if m == "qubes" or m.startswith("qubes.") or m == "qubesadmin" or m.startswith("qubesadmin.")]:
        del sys.modules[name]
    sys.path.insert(0, tree)
    try:
        if side == "admin":
            import qubes.device_protocol as m
        else:
            import qubesadmin.device_protocol as m
        return m.DeviceSerializer
    finally:
        sys.path.remove(tree)
S_send = serializer(sender_dir)
S_recv = serializer(recv_dir)
ALPHABET = ["a", " ", "=", "'", "\\", "_"]
values = [""]
for n in range(1, 4):
    values += ["".join(t) for t in itertools.product(ALPHABET, repeat=n)]
total = bad = bad_nobs = 0
examples = []
for v in values:
    for w in values:
        wire = b" ".join([S_send.pack_property("name", v), S_send.pack_property("_opt", w), S_send.pack_property("serial", v)])
        total += 1
        try:
            props, opts = S_recv.unpack_properties(wire)
            ok = props == {"name": v, "serial": v} and opts == {"opt": w}
        except Exception:
            ok = False
        if not ok:
            bad += 1
            if "\\" not in v and "\\" not in w:
                bad_nobs += 1
                if len(examples) < 5:
                    examples.append((v, w))
print(f"{total} lines, {bad} not read back correctly, of which {bad_nobs} without any backslash in either value", examples)
