import hashlib
import json
import os
import sys

LANE = "REV-1047-BEN-20261218"
R = "/srv/qubes-lab/runs/completion-20261212"
L = R + "/" + LANE
LOCAL = "/srv/lanes/" + LANE
C = R + "/COUNCIL"
PROOF = L + "/proof-for-publish/QubesOS__qubes-core-admin__1047-virt-mode"


def sha(rel):
    return hashlib.sha256(open(os.path.join(LOCAL, rel), "rb").read()).hexdigest()


facts = json.load(open(os.path.join(LOCAL, "queue", "facts.json")))
models = {
    "virt_mode commit and its tests commit (code, tests, messages)": "Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane)",
    "maintainer-view review, source choice, unit and live tests, R4.3 reads, proof page, items": "Claude Opus 5.5 (anthropic/claude-opus-5-5)",
    "reviews of the plan, the patch (rounds 1-3) and the final tree's shape": "GPT 6.3 Astra (openai/gpt-6.3-astra)",
    "PR text changes (AdminVM list item, verification paragraph)": "Claude Opus 5.5 (prose_writer.py, MODEL.txt claude-opus-5-5), cut by GPT 6.3 Astra (body rounds 1-2); unit counts and the proof link by Claude Opus 5.5 from the runs",
    "replies": "Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra (replies round 1)",
    "the ten later commits": "unchanged from the PR head (see the earlier lane PERF-855-BEN for their models); Ben Grande's carried commit kept as is",
    "Gemini": "none",
}
common_notes = ("Answers ben-grande's review 6408810711 (18 Dec 10:31 UTC) of commit 2e931e945 'vm/adminvm: add the virt_mode "
                "property': r4976157355 ('Can you query dynamically via other means? So this updates automatically once dom0 "
                "can become pvh.') and r4976159298 ('Don't write the `pv` here ...'). ")

revision = {
    "id": "REV-1047-BEN-pr1047-revision",
    "lane": LANE,
    "priority": "maintainer",
    "kind": "pr-revision",
    "repo": "QubesOS/qubes-core-admin",
    "target": "QubesOS/qubes-core-admin#1047",
    "kind_priority": "perf:low",
    "title": "Speed up PCI and block device listings [perf:low]",
    "not_before": "",
    "body_file": L + "/pr/body.final.md",
    "planned": [L + "/pr/body.final.md", L + "/bundle/qubes-core-admin-1047-virt-mode.bundle"],
    "planned_sha256": {"body.final.md": sha("pr/body.final.md")},
    "bundle": L + "/bundle/qubes-core-admin-1047-virt-mode.bundle",
    "bundle_sha256": sha("bundle/qubes-core-admin-1047-virt-mode.bundle"),
    "bundle_requires": "fb2b66d8a11b8d11ded97decce978ce9b18c6f28 (QubesOS/qubes-core-admin main, its head at 11:5x UTC on 18 Dec)",
    "branch": "device-listing-caches",
    "base": "main",
    "base_commit": "fb2b66d8a11b8d11ded97decce978ce9b18c6f28",
    "fork": "faycalbaklouti/qubes-core-admin",
    "pr_head_seen": "52ee00ac558633a23111cd9e1b62e1ab2a24de8b",
    "last_other_activity_seen": "2026-12-18T10:31:02Z",
    "head_commit": facts["head"],
    "tree_hash": facts["tree"],
    "commits": facts["commits"],
    "diff_shortstat": {"pr_head": "7 files changed, 293 insertions(+), 54 deletions(-)",
                       "revision": "8 files changed, 311 insertions(+), 54 deletions(-)"},
    "draft": True,
    "carried_commits": {facts["carried"]: "fe4b39ea34aaa0253c4ad8a160cd2ed35e53024f"},
    "carried_from": "QubesOS/qubes-core-admin#855",
    "signing": ("Eleven commits are ours (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>), "
                "unsigned, for the judge to sign without changing the tree. One is Ben Grande's carried 'Cache libvirt device "
                "nodes' (" + facts["carried"] + " = his fe4b39ea on refs/pull/855/head: author name, email and date, message "
                "bytes and verbatim patch-id identical; fe4b39ea is not on main), committed by us, as on the current PR head "
                "(60df4331 there). Only its parent changed, because commit 1 was rewritten."),
    "proof": PROOF,
    "placeholders": {"PROOF_URL": "the published README permalink of proof-for-publish/QubesOS__qubes-core-admin__1047-virt-mode"},
    "plan": L + "/PLAN.md",
    "council_record": [C + "/REV-1047-BEN-plan/round-1", C + "/REV-1047-BEN-patch/round-1", C + "/REV-1047-BEN-patch/round-2",
                       C + "/REV-1047-BEN-patch/round-3", C + "/REV-1047-BEN-shape/round-1", C + "/REV-1047-BEN-body/round-1",
                       C + "/REV-1047-BEN-body/round-2", C + "/REV-1047-BEN-body/round-3"],
    "shape_review": C + "/REV-1047-BEN-shape/round-1 (GPT 6.3 Astra: ship, clean, tree " + facts["tree"] + ")",
    "checks": {"style_commit_msgs_and_shape": L + "/checks/style-commits-shape.txt", "style_body": L + "/checks/style-body.txt",
               "unit": PROOF + "/results/unit/", "live": PROOF + "/results/live/"},
    "models": models,
    "notes": common_notes + (
        "TOOL GAP, needs the orchestrator before applying: resubmit_apply.py step4_rebuild holds any commit not authored by us "
        "('commit ... is authored by ... not by us; not re-signing it'), and only post_apply.py has the carried_commits check "
        "(check_carried). This revision re-parents Ben's carried commit (its patch, author, date and message unchanged), so the "
        "item needs resubmit_apply.py to honour carried_commits/carried_from the way post_apply.py does (a reviewed tool change), "
        "or the orchestrator's decision on another path. Any revision of #1047 meets the same gap, since the PR head already carries "
        "that commit. Body: the pr-revision sets it from body_file, so there is no separate pr-body-edit item; only the AdminVM "
        "list item, one verification paragraph and four unit-count lines change (pr/body-final-vs-live.diff). Replies: two in-thread "
        "replies (REV-1047-BEN-reply-default, REV-1047-BEN-reply-docstring) depend on this item; no reply_file here, since "
        "reply_file would post a top-level comment. Keep the PR a draft. Duplicate check (11:4x UTC): no other open item, "
        "held item or submission for #1047 besides this lane's."),
}

def reply(item_id, thread, answers, body_rel, sha_name):
    return {
        "id": item_id,
        "lane": LANE,
        "priority": "maintainer",
        "kind": "reply",
        "target": "QubesOS/qubes-core-admin#1047",
        "in_reply_to": thread,
        "answers": "https://github.com/QubesOS/qubes-core-admin/pull/1047#discussion_r%d" % thread,
        "not_before": "",
        "depends_on": ["REV-1047-BEN-pr1047-revision"],
        "body_file": L + "/" + body_rel,
        "planned": [L + "/" + body_rel],
        "planned_sha256": {sha_name: sha(body_rel)},
        "proof": PROOF,
        "placeholders": {"PROOF_URL": "the published README permalink of proof-for-publish/QubesOS__qubes-core-admin__1047-virt-mode"},
        "council_record": C + "/REV-1047-BEN-replies/round-1",
        "council_last_round": C + "/REV-1047-BEN-replies/round-1 (reply, cut-only with reader test, RESULT: clean; the text is its cut text byte for byte)",
        "style_check": L + "/checks/style-replies.txt",
        "models": {"reply text": "Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra",
                   "the change the reply reports": "Claude Opus 5.5, reviewed by GPT 6.3 Astra (patch rounds 1-3, shape round 1)",
                   "Gemini": "none"},
        "notes": common_notes + "Post in the thread of the comment named in in_reply_to, after REV-1047-BEN-pr1047-revision is pushed.",
    }

items = [revision,
         reply("REV-1047-BEN-reply-default", 4976157355, "query dynamically", "replies/reply-default.final.md", "reply-default.final.md"),
         reply("REV-1047-BEN-reply-docstring", 4976159298, "docstring", "replies/reply-docstring.final.md", "reply-docstring.final.md")]
items[2]["placeholders"] = {}
for it in items:
    json.dump(it, open(os.path.join(LOCAL, "queue", it["id"] + ".json"), "w"), indent=1)
    print("wrote", it["id"])