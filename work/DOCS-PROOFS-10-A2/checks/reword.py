import json
import re
import sys
from pathlib import Path

L = Path("/srv/lanes/DOCS-PROOFS-10-A2")


def flexible(old):
    parts = [re.escape(p) for p in old.split()]
    return re.compile(r"\s+".join(parts))


def main(spec_path):
    spec = json.loads(Path(spec_path).read_text())
    bad = 0
    for name, pairs in spec.items():
        path = L / "drafts" / f"{name}.md"
        text = path.read_text()
        for old, new in pairs:
            hits = list(flexible(old).finditer(text))
            if len(hits) != 1:
                print(f"{name}: {len(hits)} matches for: {old[:90]!r}")
                bad += 1
                continue
            m = hits[0]
            text = text[:m.start()] + new + text[m.end():]
        path.write_text(text)
        print(f"{name}: {len(pairs)} edits")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main(sys.argv[1])
