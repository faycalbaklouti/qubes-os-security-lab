#!/usr/bin/env python3
import hashlib
import json
import os
import sys

L = "/srv/qubes-lab/runs/completion-20261212/PERF-855-BEN"
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
facts = json.load(open(sys.argv[1]))


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


body = L + "/pr-qubes/body.final.md"
title_file = L + "/pr-qubes/title.txt"
bundle = L + "/perf855-qubes.bundle"
reply = L + "/reply-qubes/reply.final.md"
title = open(title_file).read().strip()

pr = {
    "id": "PERF-855-BEN-qubespr",
    "lane": "PERF-855-BEN",
    "priority": "maintainer",
    "kind": "new-pr",
    "kind_priority": "perf:low",
    "target": "QubesOS/qubes-core-admin",
    "repo": "QubesOS/qubes-core-admin",
    "base": "main",
    "base_commit": "fb2b66d8a11b8d11ded97decce978ce9b18c6f28",
    "branch": "device-listing-caches",
    "fork": "faycalbaklouti/qubes-core-admin",
    "draft": True,
    "title": title,
    "title_file": title_file,
    "body_file": body,
    "planned": [bundle, body, title_file],
    "head_commit": "ff658ebabda740ffeae68329d386c070c82de1b4",
    "commit": "ff658ebabda740ffeae68329d386c070c82de1b4",
    "tree_hash": "d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7",
    "tree": "d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7",
    "commits": facts["commits"],
    "bundle": bundle,
    "bundle_sha256": sha(bundle),
    "bundle_requires": "fb2b66d8a11b8d11ded97decce978ce9b18c6f28, QubesOS/qubes-core-admin main (still its head at 17:3x UTC on 17 Dec)",
    "pr_body_sha256_before_placeholders": sha(body),
    "reviewed_body_sha256": facts["reviewed_body_sha256"],
    "title_suffix": "[perf:low]",
    "diff_shortstat": "7 files changed, 293 insertions(+), 54 deletions(-)",
    "signing": facts["signing"],
    "placeholders": {"PROOF_URL": "permalink of the proof README published from proof-for-publish/QubesOS__qubes-core-admin__855-r44"},
    "proof": L + "/proof-for-publish/QubesOS__qubes-core-admin__855-r44",
    "plan": L + "/PLAN.md (section Resume, 17 Dec 14:21 UTC, and its revision after plan round 1)",
    "council": facts["council_pr"],
    "style_check": L + "/checks/qubes-pr.txt",
    "models": facts["models_pr"],
    "summary": L + "/SUMMARY.md",
    "related": [
        "QubesOS/qubes-core-admin#855 (ben-grande's draft; this PR carries his two PCI commits)",
        "https://github.com/ben-grande/qubes-core-admin/pull/1 (ours, into his branch; he asked to move it here)",
    ],
    "supersedes": "PERF-855-BEN-benpr's PR, ben-grande/qubes-core-admin#1, for the QubesOS repository (closing #1 is the orchestrator's call)",
    "hold": L + "/HOLD-ROUND-4.md",
    "not_before": "",
    "notes": facts["notes_pr"],
    "proof_published_from": L + "/proof-for-publish/QubesOS__qubes-core-admin__855-r44",
}

rep = {
    "id": "PERF-855-BEN-qubespr-reply",
    "lane": "PERF-855-BEN",
    "priority": "maintainer",
    "kind": "comment",
    "target": "QubesOS/qubes-core-admin",
    "target_pr_from": "PERF-855-BEN-qubespr",
    "answers": facts["answers"],
    "body_file": reply,
    "planned": [reply],
    "planned_sha256": {"reply.final.md": sha(reply)},
    "depends_on": ["PERF-855-BEN-qubespr"],
    "fill_links": {},
    "placeholders": {"PROOF_URL": "permalink of the proof README published from proof-for-publish/QubesOS__qubes-core-admin__855-r44"},
    "proof": L + "/proof-for-publish/QubesOS__qubes-core-admin__855-r44",
    "council_record": "/srv/qubes-lab/runs/completion-20261212/COUNCIL/PERF-855-BEN-qubespr-reply",
    "council_last_round": facts["council_reply"],
    "plan": L + "/PLAN.md (section Texts, and plan round 1 of PERF-855-BEN-qubespr)",
    "facts": L + "/reply-qubes/FACTS.md",
    "style_check": L + "/checks/qubes-reply.txt",
    "models": facts["models_reply"],
    "written_by": facts["reply_writer"],
    "hold": L + "/HOLD-ROUND-4.md",
    "not_before": "",
    "notes": facts["notes_reply"],
}

for item in (pr, rep):
    p = os.path.join(Q, "items", item["id"] + ".json")
    json.dump(item, open(p + ".tmp", "w"), indent=1)
    os.replace(p + ".tmp", p)
    print("wrote", p)
