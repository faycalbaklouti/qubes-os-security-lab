import re, sys
from pathlib import Path
MODELS = re.compile(r"<!-- models: [^>]+-->.*?<!-- /models: [^>]+-->", re.S)
def prot_fails(md, sc):
    text = Path(md).read_text(); prot = set()
    for m in MODELS.finditer(text):
        a = text[:m.start()].count("\n") + 1; b = text[:m.end()].count("\n") + 1
        prot.update(range(a, b + 1))
    if not prot: return None, None
    fails = [l for l in Path(sc).read_text().splitlines() if l.strip().startswith("FAIL")]
    inp = [l for l in fails if (m := re.search(r"line (\d+)", l)) and int(m.group(1)) in prot]
    other = [l for l in fails if l not in inp]
    return len(inp), len(other)
for f in sys.argv[1:]:
    d = f.split("/")[1]
    nb = prot_fails("/srv/lanes/DOCS-PROOFS-11-A2/tracker-before/" + f, "/srv/lanes/DOCS-PROOFS-11-A2/work/sc-base/" + d + ".txt")
    na = prot_fails("/srv/lanes/DOCS-PROOFS-11-A2/tracker/" + f, "/srv/lanes/DOCS-PROOFS-11-A2/work/sc/" + d + ".txt")
    if nb[0] is not None: print(f"{d[:50]:50s} protected FAIL main={nb[0]} new={na[0]} | other FAIL main={nb[1]} new={na[1]}")
