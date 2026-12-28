
import itertools, sys
side, sender_dir, recv_dir = sys.argv[1], sys.argv[2], sys.argv[3]
# the sender and the receiver are two different source trees (base or head)
import importlib, importlib.util, types
def load(modname, path):
    spec = importlib.util.spec_from_file_location(modname + "_" + path.replace("/", "_"), path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod
# the modules import siblings, so load them as part of their package with PYTHONPATH switching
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
for n in range(1, 6):
    values += ["".join(t) for t in itertools.product(ALPHABET, repeat=n)]
bad = {}
total = 0
for v in values:
    wire = S_send.pack_property("name", v) + b" " + S_send.pack_property("serial", v)
    total += 1
    try:
        props, opts = S_recv.unpack_properties(wire)
        ok = props == {"name": v, "serial": v} and not opts
        why = None if ok else f"got {props} {opts}"
    except Exception as exc:
        ok, why = False, type(exc).__name__
    if not ok:
        bad[v] = why
print(f"{total} values, {len(bad)} do not round-trip")
for v, why in list(bad.items())[:12]:
    print("  ", repr(v), why)
if bad:
    # which of the failing ones contain no backslash at all?
    nb = [v for v in bad if "\\" not in v]
    print("  failing values without any backslash:", len(nb), nb[:8])
