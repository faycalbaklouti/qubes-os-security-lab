
import sys, json, re
files = json.load(sys.stdin)
out = []
for f in files:
    t = open("/srv/qubes-lab/tracker/" + f, encoding="utf-8", errors="replace").read().split("\n")
    out.append("=== " + f)
    for i, ln in enumerate(t[:40], 1):
        if re.match(r"^\| *\**(Upstream|Status|Fix|Fixed|Reported|Kind|Priority|Tag|Advisory|Severity)", ln) or ln.startswith(">") and re.search(r"(?i)status|upstream|fixed|reported|sent", ln):
            out.append(f"{i}: {ln[:420]}")
print("\n".join(out))
