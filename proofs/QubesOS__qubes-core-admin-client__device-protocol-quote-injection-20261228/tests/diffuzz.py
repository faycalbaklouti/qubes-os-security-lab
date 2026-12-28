
import itertools, sys
side, tree, outpath = sys.argv[1], sys.argv[2], sys.argv[3]
sys.path.insert(0, tree)
if side == "admin":
    from qubes.device_protocol import DeviceSerializer as S
else:
    from qubesadmin.device_protocol import DeviceSerializer as S
ALPHABET = ["a", "_", "=", "'", " ", "\\"]
with open(outpath, "w") as out:
    for n in range(0, 8):
        for t in itertools.product(ALPHABET, repeat=n):
            raw = "".join(t).encode()
            try:
                res = repr(S.unpack_properties(raw))
            except Exception as exc:
                res = "ERR"
            out.write(res + "\n")
