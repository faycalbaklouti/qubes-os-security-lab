import sys

path = sys.argv[1]
src = open(path).read()
old = (
    "                # another running qube has this address, keep its rules\n"
    "                continue\n"
)
new = (
    "                # another running qube has this address, keep its rules\n"
    "                return\n"
)
if src.count(old) != 1:
    sys.exit("mutation target found {} times".format(src.count(old)))
open(path, "w").write(src.replace(old, new))
print("mutated: continue -> return in the shared-address check")
