import re
import sys
from pathlib import Path

FENCE = re.compile(r"^([ \t]*)(```|~~~)([^\n]*)\n(.*?)^\1\2[ \t]*$", re.S | re.M)
MODELS = re.compile(r"<!-- models: (.+?) -->\n.*?<!-- /models: \1 -->\n", re.S)
SLOT = re.compile(r"^@@(FENCE (\d+)(?: lang=(\w+))?|MODELS)@@$", re.M)
L = Path("/srv/lanes/DOCS-PROOFS-10-A2")


def blocks(text):
    return list(FENCE.finditer(text)), [m.group(0) for m in MODELS.finditer(text)]


def fill(base, draft):
    fences, models = blocks(base)

    def one(m):
        if m.group(1) == "MODELS":
            if len(models) != 1:
                raise SystemExit(f"expected one models block, found {len(models)}")
            return models[0].rstrip("\n")
        f = fences[int(m.group(2)) - 1]
        lang = m.group(3)
        if lang:
            if f.group(3).strip():
                raise SystemExit(f"fence {m.group(2)} already has a language")
            return f"{f.group(1)}{f.group(2)}{lang}\n{f.group(4)}{f.group(1)}{f.group(2)}"
        return f.group(0)

    out = SLOT.sub(one, draft)
    used = {int(n) for n in re.findall(r"^@@FENCE (\d+)", draft, re.M)}
    missing = [i + 1 for i in range(len(fences)) if i + 1 not in used]
    return out, missing


def main(names):
    for name in names:
        base = (L / "base" / f"{name}.md").read_text()
        draft = (L / "drafts" / f"{name}.md").read_text()
        out, missing = fill(base, draft)
        dest = L / "tracker" / "proofs" / name / "README.md"
        dest.write_text(out)
        print(f"{name}: written, fences not placed: {missing or 'none'}")


if __name__ == "__main__":
    if sys.argv[1:2] == ["--list"]:
        for name in sys.argv[2:]:
            fences, models = blocks((L / "base" / f"{name}.md").read_text())
            print(f"== {name}: {len(fences)} fences, {len(models)} models blocks")
            for i, f in enumerate(fences, 1):
                first = f.group(4).split("\n", 1)[0]
                print(f"  {i:2d} lang={f.group(3).strip() or '-':5s} lines={f.group(4).count(chr(10)):3d} {first[:90]}")
    else:
        main(sys.argv[1:])
