import re
import sys
from pathlib import Path

L = Path("/srv/lanes/DOCS-PROOFS-10-A2")
FENCE = re.compile(r"^([ \t]*)(```|~~~)([^\n]*)\n(.*?)^\1\2[ \t]*$", re.S | re.M)
MODELS = re.compile(r"<!-- models: (.+?) -->\n.*?<!-- /models: \1 -->\n", re.S)

for name in sys.argv[1:]:
    text = (L / "base" / f"{name}.md").read_text()
    n = 0

    def slot(m):
        global n
        n += 1
        return f"@@FENCE {n}@@"

    text = FENCE.sub(slot, text)
    text = MODELS.sub("@@MODELS@@\n", text)
    out = L / "drafts" / f"{name}.md"
    if out.exists():
        raise SystemExit(f"{out} exists")
    out.write_text(text)
    print(name, n, "fences")
