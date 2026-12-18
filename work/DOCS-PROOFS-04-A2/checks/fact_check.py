import re, subprocess, sys
BASE = "6bf3647f8b8f94532f309fad17a8c724462f1fd6"
T = "/srv/lanes/DOCS-PROOFS-04-A2/tracker"
def old(p):
    return subprocess.run(["git", "-C", T, "show", f"{BASE}:{p}"], capture_output=True, text=True, check=True).stdout
def norm(s):
    return re.sub(r"\s+", " ", s)
for p in sys.argv[1:]:
    a, b = old(p), open(f"{T}/{p}").read()
    nb = norm(b)
    toks = set(re.findall(r"`([^`\n]{2,})`", a))
    toks |= set(re.findall(r"\b[0-9a-f]{7,64}\b", a))
    toks |= set(re.findall(r"\b\d[\d,.]*\s?(?:s|ms|MiB|GiB|KB|MB|B|bytes|%|packets|UDP|qubes)\b", a))
    toks |= set(re.findall(r"\]\(([^)#\s]+)\)", a))
    miss = sorted(t for t in toks if norm(t) not in nb and t.strip("`") not in nb)
    print(f"== {p.split('/')[1]}: {len(toks)} tokens, {len(miss)} not found")
    for t in miss:
        print("   ", t[:110])
