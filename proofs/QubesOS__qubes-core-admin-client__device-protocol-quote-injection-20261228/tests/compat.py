
import pickle, sys
VALUES = ["SanDisk Corp. Ultra", "it's", 'say "x" = 5%', "a\\b", "a\\\\b", "Ultra\\", "self="]
mode, path = sys.argv[1], sys.argv[2]
if mode == "send":
    from qubes.device_protocol import DeviceSerializer as S
    pickle.dump([S.pack_property("name", v) + b" " + S.pack_property("serial", "1") for v in VALUES], open(path, "wb"))
else:
    from qubesadmin.device_protocol import DeviceSerializer as S
    for value, wire in zip(VALUES, pickle.load(open(path, "rb"))):
        try:
            props = S.unpack_properties(wire)[0]
            got = "ok" if props == {"name": value, "serial": "1"} else f"got {props}"
        except AssertionError as exc:
            got = f"error: {exc}"
        print(f"  {value!r:26} {got}")
