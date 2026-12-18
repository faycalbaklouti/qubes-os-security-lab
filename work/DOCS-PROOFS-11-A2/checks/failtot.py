import re, sys
from pathlib import Path
MODELS = re.compile(r"<!-- models: [^>]+-->.*?<!-- /models: [^>]+-->", re.S)
def other(md, sc):
    text = Path(md).read_text(); prot = set()
    for m in MODELS.finditer(text):
        a = text[:m.start()].count("\n") + 1; b = text[:m.end()].count("\n") + 1
        prot.update(range(a, b + 1))
    fails = [l for l in Path(sc).read_text().splitlines() if l.strip().startswith("FAIL")]
    return [l for l in fails if not ((m := re.search(r"line (\d+)", l)) and int(m.group(1)) in prot)]
tb = ta = 0; pages_b = pages_a = 0
for f in sys.argv[1:]:
    d = f.split("/")[1]
    b = other("/srv/lanes/DOCS-PROOFS-11-A2/tracker-before/" + f, "/srv/lanes/DOCS-PROOFS-11-A2/work/sc-base/" + d + ".txt")
    a = other("/srv/lanes/DOCS-PROOFS-11-A2/tracker/" + f, "/srv/lanes/DOCS-PROOFS-11-A2/work/sc/" + d + ".txt")
    tb += len(b); ta += len(a); pages_b += bool(b); pages_a += bool(a)
print("FAIL outside protected sections: main", tb, "on", pages_b, "pages; new", ta, "on", pages_a, "pages")
