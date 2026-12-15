import json, glob
for f in sorted(glob.glob("*.json")):
    m = json.load(open(f)); print(f.replace("EXP-U28-qubes-doc-", ""), "| keys:", ",".join(m.keys()), "| kind:", m.get("kind"), "| not_before:", repr(m.get("not_before", "<absent>")))
