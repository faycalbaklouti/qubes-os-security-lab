#!/usr/bin/python3
import hashlib
import json
import os
import sys

A = "/srv/qubes-lab/runs/completion-20261212/REV-1046-BEN-20261218"
LANE = "REV-1046-BEN-20261218"
W = "/srv/lanes/REV-1046-BEN-20261218/work"
meta = json.load(open(os.path.join(W, "items-meta.json")))


def sha(path):
    return hashlib.sha256(open(path.replace(A, W + "/out"), "rb").read()).hexdigest()


body = A + "/pr/body.final.md"
reply = A + "/reply/reply.final.md"
proof = A + "/proof-for-publish/QubesOS__qubes-core-admin__qubesd-startup"
answers = ["ben-grande on QubesOS/qubes-core-admin#1046, 18 Dec 2026 10:14 UTC (issuecomment 7837353740): \"Some tables of "
           "the description are rendered as code and not as markdown table.\" and, on Testing and verification, \"This is "
           "using benchmarks from R4.3, not R4.4. You can do both on the table.\""]
common = {
    "lane": LANE,
    "priority": "maintainer",
    "target": "QubesOS/qubes-core-admin#1046",
    "repo": "QubesOS/qubes-core-admin",
    "answers": answers,
    "proof": proof,
    "plan": A + "/council-in/PLAN.md",
    "not_before": "",
    "written_by": "anthropic/claude-opus-5-5",
}
items = {
    LANE + "-body": {
        "id": LANE + "-body",
        **common,
        "kind": "pr-body-edit",
        "branch": "lookup-without-sorting",
        "base": "main",
        "pr_head_seen": "f191e17f304bcb18e9dd80d31a338938b06d11e4",
        "head_commit": "f191e17f304bcb18e9dd80d31a338938b06d11e4",
        "tree_hash": "12a7c7a700e7b0fb700ef17fb63f81c75d287e11",
        "title": "Look up qubes by name without sorting them [perf:low]",
        "title_suffix": "[perf:low]",
        "body_file": body,
        "planned": [body],
        "planned_sha256": {"body.final.md": sha(body)},
        "placeholders": {"PROOF_URL": "permalink of the proof README published from " + proof + " (an update of the page "
                         "published at tracker 94c5b085, same folder name)"},
        "facts": A + "/pr/FACTS.filled.md",
        "council_record": "/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-1046-BEN-body",
        "council_last_round": meta["body_round"],
        "style_check": A + "/checks/style.txt",
        "models": meta["body_models"],
        "notes": meta["body_notes"],
    },
    LANE + "-reply": {
        "id": LANE + "-reply",
        **common,
        "kind": "comment",
        "body_file": reply,
        "planned": [reply],
        "planned_sha256": {"reply.final.md": sha(reply)},
        "depends_on": [LANE + "-body"],
        "facts": A + "/reply/FACTS.md",
        "council_record": "/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-1046-BEN-reply",
        "council_last_round": meta["reply_round"],
        "style_check": A + "/checks/style.txt",
        "models": meta["reply_models"],
        "notes": meta["reply_notes"],
    },
}
out = os.path.join(W, "out", "queue")
os.makedirs(out, exist_ok=True)
for name, item in items.items():
    with open(os.path.join(out, name + ".json"), "w") as f:
        json.dump(item, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("WROTE", name, item["planned_sha256"])
sys.exit(0)
