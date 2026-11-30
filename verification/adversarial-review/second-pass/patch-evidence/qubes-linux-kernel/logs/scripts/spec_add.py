
import sys, pathlib
spec = pathlib.Path(sys.argv[1]); num = sys.argv[2]; name = sys.argv[3]
s = spec.read_text()
if "# Xen drivers:" not in s:
    anchor = "Patch63: xen-pciback-pm-suspend.patch\n"
    assert s.count(anchor) == 1
    s = s.replace(anchor, anchor + "\n# Xen drivers:\n")
lines = s.split("\n")
idx = lines.index("# Xen drivers:")
j = idx + 1
while lines[j].startswith("Patch"):
    j += 1
lines.insert(j, "Patch%s: %s" % (num, name))
spec.write_text("\n".join(lines))
print("spec: Patch%s: %s" % (num, name))
