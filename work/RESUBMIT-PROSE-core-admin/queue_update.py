#!/usr/bin/env python3
import hashlib
import json
import os
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
P = f"{R}/RESUBMIT-PROSE-core-admin"
n, rnd = sys.argv[1], sys.argv[2]
item = f"{R}/JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-{n}.json"
body = f"{P}/PR-{n}/body.md"
council = f"{R}/COUNCIL/RESUBMIT-PROSE-core-admin-{n}"
summary = f"{council}/round-{rnd}/SUMMARY.md"
if "RESULT: clean" not in open(summary, encoding="utf-8").read():
    sys.exit(f"round {rnd} of {council} is not clean")
sha = hashlib.sha256(open(body, "rb").read()).hexdigest()
inputs = f"{council}/round-{rnd}/inputs/body.md"
if os.path.exists(inputs):
    if hashlib.sha256(open(inputs, "rb").read()).hexdigest() != sha:
        sys.exit("body.md differs from the text the last clean round judged")
checks = f"{P}/proof-for-publish/QubesOS__qubes-core-admin__{n}-checks"
if not os.path.isfile(f"{checks}/README.md"):
    sys.exit(f"{checks}/README.md is missing")
if "PROOF_URL" not in open(body, encoding="utf-8").read():
    sys.exit("body.md doesn't link the checks folder")
d = json.load(open(item, encoding="utf-8"))
previous = d.get("proof")
if previous and previous != checks:
    if not str(previous).startswith("http"):
        sys.exit(f"existing proof {previous} is not a published permalink")
    d.setdefault("proof_existing", previous)
d["proof"] = checks
d["proof_author_lane"] = "RESUBMIT-PROSE-core-admin"
d["body_file"] = body
title = f"{P}/PR-{n}/title.txt"
if os.path.exists(title):
    d["title_file"] = title
d["body_council"] = council
d["model_line_sources"] = {
    "record": f"{P}/PR-{n}/MODEL-SOURCES.md",
    "earlier_steps": f"{R}/RESUBMIT-ATTRIB/attribution.json (entry QubesOS/qubes-core-admin#{n})",
    "this_revision": f"{R}/RESUBMIT-CODE-core-admin/PR-{n}/FACTS.md, section 'Models, for the disclosure line', and COUNCIL/RESUBMIT-CODE-core-admin-{n}/round-*/SUMMARY.md",
    "prose_critics": f"{council}/round-*/SUMMARY.md (valid critiques only)",
    "text": "Claude Opus 5.5, this lane (session model anthropic/claude-opus-5-5; short spans on ai-gateway-anthropic/claude-opus-5-5, the same model)",
    "body_sha256": sha,
}
tmp = item + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(d, f, indent=1, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, item)
print(f"updated {item}: body_file, body_council, model_line_sources; body sha256 {sha}")
