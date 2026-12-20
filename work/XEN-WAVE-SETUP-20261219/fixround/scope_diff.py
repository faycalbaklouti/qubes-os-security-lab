import csv, sys
old_path, new_path = sys.argv[1], sys.argv[2]
def load(p):
    return {(r["tree"], r["path"]): r for r in csv.DictReader(open(p), delimiter="\t", quoting=csv.QUOTE_NONE)}
old, new = load(old_path), load(new_path)
for k in sorted(set(old) | set(new)):
    o, n = old.get(k), new.get(k)
    if o is None:
        print("ADDED", k, n["class"], n["reachability note"][:90]); continue
    if n is None:
        print("REMOVED", k, o["class"], o["reachability note"][:90]); continue
    cols = [c for c in o if o[c] != n[c]]
    if not cols:
        continue
    if cols == ["reachability note"] and o["class"] == n["class"] == "NB":
        print("NBNOTE", k, "|", o["reachability note"], "->", n["reachability note"]); continue
    print("CHANGED", k, cols, o["class"], "->", n["class"], "|", n["reachability note"][:110])
