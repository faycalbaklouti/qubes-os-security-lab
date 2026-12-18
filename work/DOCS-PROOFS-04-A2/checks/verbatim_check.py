import re
import subprocess
import sys

BASE = "6bf3647f8b8f94532f309fad17a8c724462f1fd6"
TRACKER = "/srv/lanes/DOCS-PROOFS-04-A2/tracker"
MODELS = re.compile(r"<!-- models: (.+?) -->\n.*?<!-- /models: \1 -->\n", re.S)
FENCE = re.compile(r"^([ \t]*)(```|~~~)[^\n]*\n(.*?)^\1\2[ \t]*$", re.S | re.M)


def old(path):
    return subprocess.run(["git", "-C", TRACKER, "show", f"{BASE}:{path}"], capture_output=True, text=True, check=True).stdout


def main(paths):
    bad = 0
    for path in paths:
        before, after = old(path), open(f"{TRACKER}/{path}").read()
        problems = []
        for m in MODELS.finditer(before):
            if m.group(0) not in after:
                problems.append(f"models block for {m.group(1)} changed or missing")
        for m in FENCE.finditer(before):
            if m.group(3) not in after:
                problems.append(f"fenced block starting {m.group(3)[:60]!r} changed or missing")
        print(f"{'OK  ' if not problems else 'FAIL'} {path}: {len(MODELS.findall(before))} models blocks, {len(FENCE.findall(before))} fences")
        for p in problems:
            print(f"     {p}")
        bad += bool(problems)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
