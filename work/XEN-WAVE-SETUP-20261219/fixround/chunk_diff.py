import csv, sys
def load(p):
    return list(csv.DictReader(open(p), delimiter="\t", quoting=csv.QUOTE_NONE))
old, new = load(sys.argv[1]), load(sys.argv[2])
assert [r["chunk id"] for r in old] == [r["chunk id"] for r in new], "chunk ids or order changed"
fixed_cols = ["chunk id", "tree", "files and line ranges", "functions", "lines"]
for o, n in zip(old, new):
    assert all(o[c] == n[c] for c in fixed_cols), (o["chunk id"], [c for c in fixed_cols if o[c] != n[c]])
    if o != n:
        print(f"{n['chunk id']}\t{o['class']} -> {n['class']}\t{o['priority']} -> {n['priority']}\t{n['files and line ranges'][:150]}")
print("rows", len(new), "changed", sum(o != n for o, n in zip(old, new)))
