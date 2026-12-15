import sys
p = sys.argv[1]
dry = len(sys.argv) > 2 and sys.argv[2] == "--dry-run"
s = open(p).read()
anchor = '            transport_rpc = target_info["transport_rpc"]\n'
old = 'f"service={transport_rpc}+{request.target}+{request.service}{request.argument}",'
new = 'f"service={transport_rpc}+{target_name}+{request.service}{request.argument}",'
assert s.count(anchor) == 1, "anchor count %d" % s.count(anchor)
assert s.count(old) == 1, "old line count %d" % s.count(old)
assert "from ..utils import" in s and "uuid_to_name" in s.split("class ")[0], "uuid_to_name not imported"
s = s.replace(anchor, anchor + '            target_name = uuid_to_name(request.system_info["domains"], target)\n')
s = s.replace(old, new)
if dry:
    print("dry-run OK: both anchors found once, uuid_to_name imported")
else:
    open(p, "w").write(s)
    print("fix applied to", p)
