import json, sys
p = sys.argv[1]
d = json.load(open(p))
add = open(sys.argv[2]).read().strip()
if "Duplicate check" not in d["notes"]:
    d["notes"] = d["notes"].rstrip() + " " + add
json.dump(d, open(p, "w"), indent=2)
open(p, "a").write("\n")
print("notes chars:", len(d["notes"]))
