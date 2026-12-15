import collections, re, sys
sys.path.insert(0, "/srv/lanes/REV-999-PROOF/raw/scripts")
from sanitize import clean

RAW = "/srv/lanes/REV-999-PROOF/raw/unit/full"
PAT = re.compile(r"^E +[A-Za-z_.]+(?:Error|Exception): .*")
out = ["The exception lines of the failing tests in the full pytest output of the two whole-suite runs, counted.",
       "$ grep -E '^E +[A-Za-z_.]+(Error|Exception): ' <full output> | sed 's/^E *//' | sort | uniq -c | sort -rn", ""]
for name, label in (("main", "main"), ("rev", "the commit")):
    lines = open(f"{RAW}/{name}.txt", errors="replace").read().splitlines()
    head = lines[0]
    summary = [l for l in lines if re.search(r"\d+ passed", l)][-1]
    ids = sum(1 for l in lines if l.startswith(("FAILED ", "ERROR ")))
    c = collections.Counter(re.sub(r"^E +", "", l) for l in lines if PAT.match(l))
    out += [f"== {label}", head, summary, f"{ids} FAILED/ERROR lines, {sum(c.values())} exception lines"]
    out += [f"{n:7d} {msg}" for msg, n in sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))]
    out.append("")
text = clean("\n".join(out).rstrip("\n"))
open(sys.argv[1], "w").write(text)
print(text)
print("leftover", [w for w in ("perf3bm", "e2e-", "REV-999", "/srv/lanes", "aws") if w in text])
