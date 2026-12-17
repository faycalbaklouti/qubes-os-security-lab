#!/usr/bin/env python3
"""Write the two queue items for the #1044 revision (pr-revision and the reply) into ben3/queue/."""
import hashlib
import json
import os
import sys

LANE = "RESUBMIT-V3-core-admin-1029"
RA = "/srv/qubes-lab/runs/completion-20261212/" + LANE
L = "/srv/lanes/" + LANE + "/ben3"
COUNCIL = "/srv/qubes-lab/runs/completion-20261212/COUNCIL/"


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


facts = json.load(open(L + "/item-facts.json"))
body_local, reply_local = L + "/pr/body-final.md", L + "/reply/reply-final.txt"
bundle_local = L + "/pr/qubes-core-admin-netvm-detach-on-set.bundle"
proof = RA + "/proof-for-publish/QubesOS__qubes-core-admin__netvm-detach-failure"
pr_id = LANE + "-ben3-pr1044"
reply_id = LANE + "-ben3-reply-1044"
common = {
    "lane": LANE,
    "priority": "maintainer",
    "repo": "QubesOS/qubes-core-admin",
    "target": "QubesOS/qubes-core-admin#1044",
    "not_before": "",
    "proof": proof,
    "plan": RA + "/ben3/PLAN.md",
    "answers": "ben-grande, #1044 issue comment 7821201640 (2026-12-17T21:15:25Z)",
    "last_other_activity_seen": "2026-12-17T21:15:25Z",
    "models": facts["models"],
}
pr = dict(common)
pr.update({
    "id": pr_id,
    "kind": "pr-revision",
    "kind_priority": "bug:low",
    "title": "Detach the old net qube in property-set:netvm [bug:low]",
    "body_file": RA + "/ben3/pr/body-final.md",
    "planned": [RA + "/ben3/pr/body-final.md",
                RA + "/ben3/pr/qubes-core-admin-netvm-detach-on-set.bundle"],
    "planned_sha256": {"body-final.md": sha(body_local)},
    "bundle": RA + "/ben3/pr/qubes-core-admin-netvm-detach-on-set.bundle",
    "bundle_sha256": sha(bundle_local),
    "branch": "netvm-detach-on-set",
    "base": "main",
    "base_commit": "fb2b66d8a11b8d11ded97decce978ce9b18c6f28",
    "fork": "faycalbaklouti/qubes-core-admin",
    "pr_head_seen": "1a23f94e7da882e89570fdbee2085ba682903392",
    "head_commit": facts["head_commit"],
    "tree_hash": facts["tree_hash"],
    "diff_shortstat": facts["diff_shortstat"],
    "draft": True,
    "signing": "three commits unsigned; the judge signs them without changing the tree",
    "placeholders": {"PROOF_URL": "the published proof README permalink of " + proof},
    "council": facts["council_pr"],
    "checks": facts["checks"],
    "notes": facts["notes_pr"],
})
reply = dict(common)
reply.update({
    "id": reply_id,
    "kind": "comment",
    "planned": [RA + "/ben3/reply/reply-final.txt"],
    "planned_sha256": {"reply-final.txt": sha(reply_local)},
    "after": [pr_id],
    "depends_on": [pr_id],
    "council": facts["council_reply"],
    "notes": facts["notes_reply"],
})
os.makedirs(L + "/queue", exist_ok=True)
for item in (pr, reply):
    for path in item["planned"]:
        local = path.replace(RA, "/srv/lanes/" + LANE)
        if not os.path.exists(local):
            sys.exit("missing planned file " + local)
    with open("%s/queue/%s.json" % (L, item["id"]), "w") as f:
        json.dump(item, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("wrote", item["id"])
