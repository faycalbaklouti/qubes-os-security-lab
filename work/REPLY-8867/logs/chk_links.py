import re, pathlib, sys
root = pathlib.Path(sys.argv[1])
s = (root / "README.md").read_text()
links = re.findall(r"\]\(([^)#]+)\)", s)
bad = [l for l in links if not l.startswith("http") and not (root / l).exists()]
print("links:", len(links), "missing:", bad)
print("README chars:", len(s))
