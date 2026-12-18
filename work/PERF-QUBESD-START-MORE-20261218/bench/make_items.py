#!/usr/bin/python3
"""Write the three new-pr items of PERF-QUBESD-START-MORE-20261218 into the lane's queue/ folder.

usage: make_items.py   (run on aws2 after the PR texts are final; paths point at the lab host)
"""
import hashlib
import json
import os
import subprocess

S = "/srv/lanes/PERF-QUBESD-START-MORE-20261218"
LA = "/srv/qubes-lab/runs/completion-20261212/PERF-QUBESD-START-MORE-20261218"
REPO = S + "/src/qubes-core-admin"
COUNCIL = "/srv/qubes-lab/runs/completion-20261212/COUNCIL/"
ITEMS = [
    ("entrypoints", "entry-points-once", "entry-points", "QubesOS__qubes-core-admin__entry-points-once", 2,
     "https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022",
     "ben-grande on #855, 18 Dec 10:19 UTC: \"If it saves 0,1s, that is good\" and \"Yes, separate PRs.\" (the one-time entry point scan)"),
    ("sortkey", "domains-sort-key", "sort-key", "QubesOS__qubes-core-admin__domains-sort-key", 3,
     "https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022",
     "ben-grande on #855, 18 Dec 10:19 UTC: \"Yes, separate PRs.\" (the sort key for vms()) and his condition that tests validate the admin.vm.List order"),
    ("netvmloop", "netvm-loop-walk", "netvm-loop", "QubesOS__qubes-core-admin__netvm-loop-walk", 3,
     "https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740",
     "ben-grande on #1046, 18 Dec 10:14 UTC: \"Find other such cases that could speed up qubesd start and add them to separate PRs.\""),
]
COMMON = (" Non-security, but requested by a maintainer, so the non-security stop and the one-open-PR-per-repository pacing"
          " don't apply. Ready for review, not a draft. Priority proposal perf:low (PRIORITY-QUESTION.md for the priority"
          " judge). The three PRs of this lane and #1046 (head f191e17f) merge cleanly in every combination (git merge-tree),"
          " and the touched test modules fail the same tests on the three-way merge as on main (logs/combined.log). They"
          " don't touch the scope of #1047 (PCI and block device caches) or of #1046, whose description another lane revises."
          " The body has PROOF_URL once, in the Testing and verification spoiler, for the publisher to replace.")
NOTES = {
    "entrypoints": "Answers ben-grande on #855 (issuecomment 7837492022, 18 Dec 10:19 UTC), who asked for the one-time entry"
                   " point scan as its own PR and counts about 0.1 s as worthwhile. The gain is about 0.1 s per start at every"
                   " size (import and load, R4.4 lab and R4.3 bare metal); the nested restart A/B shows it within the lab's"
                   " noise, which the body says. Behaviour change, stated in the body: an entry point that a package adds"
                   " while qubesd runs is seen after a qubesd restart. On R4.3 the change was measured on release4.3 with"
                   " b02b513c cherry-picked; b02b513c is not in release4.3 (follow-up in SUMMARY.md); no release4.3 PR." + COMMON,
    "sortkey": "Answers ben-grande on #855 (issuecomment 7837492022, 18 Dec 10:19 UTC): 'Yes, separate PRs' for the sort key,"
               " with his condition that tests validate the admin.vm.List order. Those tests are test_005_vms and"
               " test_002_vm_list_filter in the first commit (they pass on main) and test_120 and test_003 for a RemoteVM in"
               " the third. Gain with 316 qubes: about 0.4 s of a 2.9 s restart on main, 0.1 s on top of #1046. Behaviour"
               " change, stated in the body: a RemoteVM named before dom0 now always sorts after it. The restart A/B package"
               " was built before one unused import was removed; a package of the final head passed the same checks"
               " (results/lab/ab-sk2). The commits cherry-pick cleanly onto release4.3; no release4.3 PR." + COMMON,
    "netvmloop": "Answers ben-grande on #1046 (issuecomment 7837353740, 18 Dec 10:14 UTC): other cases that slow down the"
                 " qubesd start, as separate PRs. Gain with 316 qubes: about 0.3 s of a 2.9 s restart; nothing with 16"
                 " qubes (the cost grows with the square of the number of qubes). No behaviour change: same messages, same"
                 " repair at load (the 'Loop at load' fold), same refusals in the setters. Marek wrote the load check"
                 " (0afee4b0). The commits cherry-pick cleanly onto release4.3; no release4.3 PR." + COMMON,
}


def git(*args):
    return subprocess.run(["git", "-C", REPO] + list(args), check=True, capture_output=True, text=True).stdout.strip()


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


os.makedirs(S + "/out/queue", exist_ok=True)
for short, branch, plans, proof, rounds, answers_url, answers in ITEMS:
    item_id = "PERF-QUBESD-START-MORE-" + short
    head = git("rev-parse", branch)
    tree = git("rev-parse", branch + "^{tree}")
    commits = git("log", "--reverse", "--format=%H %s", "origin/main.." + branch).splitlines()
    title = open(S + "/out/pr/" + plans + "/title.txt").read().strip()
    local = {
        "bundle": S + "/out/bundles/" + branch + ".bundle",
        "body": S + "/out/pr/" + plans + "/body.final.md",
        "title": S + "/out/pr/" + plans + "/title.txt",
    }
    remote = {
        "bundle": LA + "/bundles/" + branch + ".bundle",
        "body": LA + "/pr/" + plans + "/body.final.md",
        "title": LA + "/pr/" + plans + "/title.txt",
    }
    item = {
        "id": item_id,
        "lane": "PERF-QUBESD-START-MORE-20261218",
        "priority": "maintainer",
        "kind": "new-pr",
        "kind_priority": "perf:low (proposal; PRIORITY-QUESTION.md for the priority judge)",
        "target": "QubesOS/qubes-core-admin",
        "repo": "QubesOS/qubes-core-admin",
        "base": "main",
        "base_commit": git("rev-parse", "origin/main"),
        "branch": branch,
        "fork": "faycalbaklouti/qubes-core-admin",
        "draft": False,
        "title": title,
        "title_file": remote["title"],
        "body_file": remote["body"],
        "planned": [remote["bundle"], remote["body"], remote["title"]],
        "planned_sha256": {os.path.basename(v): sha(v) for v in local.values()},
        "head_commit": head,
        "commit": head,
        "tree_hash": tree,
        "tree": tree,
        "commits": commits,
        "bundle": remote["bundle"],
        "bundle_sha256": sha(local["bundle"]),
        "bundle_requires": git("rev-parse", "origin/main") + ", QubesOS/qubes-core-admin main",
        "diff_shortstat": git("diff", "--shortstat", "origin/main", branch),
        "signing": "All commits ours (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>), unsigned, for the judge to sign without changing the tree.",
        "reviewed_body_sha256": sha(local["body"]),
        "placeholders": {"PROOF_URL": "permalink of the proof README published from proof-for-publish/" + proof},
        "proof": LA + "/proof-for-publish/" + proof,
        "plan": LA + "/plans/" + plans + "/PLAN.md (choice recorded at its end after plan round 1)",
        "council_record": COUNCIL + item_id + " and " + COUNCIL + item_id + "-pr-body",
        "council": {"plan": COUNCIL + item_id + "/round-1 (plan, gpt-6.3-astra; every point answered in RESPONSES.md)",
                    "shape": COUNCIL + item_id + "/round-%d (shape, gpt-6.3-astra, VERDICT: ship, BLOCKING: none, tree %s)" % (rounds, tree),
                    "prose": COUNCIL + item_id + "-pr-body/round-1 (prose, cut-only + reader, gpt-6.3-astra, RESULT: clean; final = cut"
                             " text with the restorations listed in RESPONSES.md and style-check fixes)"},
        "facts": LA + "/pr/" + plans + "/FACTS.md",
        "priority_question": LA + "/plans/" + plans + "/PRIORITY-QUESTION.md",
        "style_check": LA + "/checks/ (style-" + plans + ".txt, style-shape-" + branch + ".txt, style-commits-" + branch
                       + ".txt, style-readme-" + branch + ".txt: 0 failures everywhere; warnings answered in SUMMARY.md)",
        "models": {
            "profile, duplicate check, measurements, plan": "Claude Opus 5.5 (anthropic/claude-opus-5-5)",
            "code, tests, commit messages": "Claude Opus 5.5 (anthropic/claude-opus-5-5)",
            "plan review and shape review": "GPT 6.3 Astra (openai/gpt-6.3-astra)",
            "RPM builds, benchmarks, unit tests, lint, proof README": "Claude Opus 5.5 (anthropic/claude-opus-5-5)",
            "PR text": "Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5, second run on the completed fact"
                       " sheet; edits after the prose round by Claude Opus 5.5)",
            "cut and reader of the PR text": "GPT 6.3 Astra (openai/gpt-6.3-astra)",
            "no Gemini model took part": "transcript model mix: all claude-opus-5-5 via anthropic",
        },
        "written_by": "anthropic/claude-opus-5-5",
        "answers": [answers_url + " (" + answers + ")"],
        "related": ["QubesOS/qubes-core-admin#1046", "QubesOS/qubes-core-admin#855", "QubesOS/qubes-core-admin#1047"],
        "not_before": "",
        "notes": NOTES[short],
    }
    path = S + "/out/queue/" + item_id + ".json"
    with open(path, "w") as f:
        json.dump(item, f, indent=1)
    print("WROTE", path, title, head, tree)
