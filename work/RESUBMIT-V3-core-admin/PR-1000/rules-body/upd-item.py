import hashlib, json, os

R = "/srv/qubes-lab/runs/completion-20261212"
D = R + "/RESUBMIT-V3-core-admin/PR-1000"
ITEM = R + "/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-PR-1000-rules.json"
C = R + "/COUNCIL/"

it = json.load(open(ITEM))
assert it["tree_hash"] == "4a031e1883fe1fc82abddb701e2534179a0dd2a3"
assert it["bundle_sha256"] == hashlib.sha256(open(D + "/rules/qubes-core-admin-1000.bundle", "rb").read()).hexdigest()
body = open(D + "/body.md", "rb").read()
assert b"PROOF_URL" not in body and it["proof"].split("/blob/")[1].split("/")[0].encode() in body

it["priority"] = "maintainer"
it["not_before"] = ""
for r in ["RESUBMIT-V3-core-admin-PR-1000-rules-body-plan/round-1",
          "RESUBMIT-V3-core-admin-PR-1000-rules-body-plan/round-2",
          "RESUBMIT-V3-core-admin-PR-1000-rules-body-plan/round-3",
          "RESUBMIT-V3-core-admin-PR-1000-rules-body/round-1"]:
    p = C + r
    assert os.path.isdir(p), p
    if p not in it["council_record"]:
        it["council_record"].append(p)
it["council_plan_body"] = {
    "record": C + "RESUBMIT-V3-core-admin-PR-1000-rules-body-plan",
    "rounds": 3,
    "last_round": "blocking (2 points on which recorded lines the folds quote; both fixed in FACTS.md before writing, see RESPONSES-plan-r3.md)",
    "responses": [D + "/rules-body/RESPONSES-plan-r1.md", D + "/rules-body/RESPONSES-plan-r2.md", D + "/rules-body/RESPONSES-plan-r3.md"],
}
it["council_prose_body"] = {
    "record": C + "RESUBMIT-V3-core-admin-PR-1000-rules-body/round-1",
    "result": "clean: 9 cuts applied, 0 open reader points, title unchanged",
    "responses": D + "/rules-body/RESPONSES.md",
}
it["checks"]["plan_body"] = D + "/rules-body/PLAN.md"
it["checks"]["facts_body"] = D + "/rules-body/FACTS.md"
it["checks"]["style_body_1813"] = D + "/rules-body/style-body.txt"
it["checks"]["body_before_1813"] = D + "/rules-body/body-before-1813.md"
it["proof_placeholders_replaced"] = [[D + "/body.md", hashlib.sha256(body).hexdigest()]]
it["models"]["correction of the PR text (decision of 18:13Z)"] = (
    "Claude Fable 5.1 (text, prose_writer.py); plan and fact sheet by Claude Opus 5.5; "
    "plan rounds and cut-only round by GPT 6.3 Astra")
it["notes"] = it["notes"] + (
    " | 16 Dec 18:4x UTC, answer to the hold of 18:13Z (ORCHESTRATOR-DECISIONS.md): tree 4a031e18, bundle, head and title unchanged; "
    "only body.md changed (previous body kept in rules-body/body-before-1813.md). "
    "(1) No live re-run, as decided; the text says the live test ran the earlier form, that Firewall.__eq__ makes both comparisons give the same result, and that the new unit test covers the current comparison. "
    "(3) Fixed: the fold says 'a package built from release4.3 plus the earlier form of this change', and the after-fold is titled 'After: the earlier form of this change'. "
    "(2)/(4) Fixed: the visible text keeps one clause of what was shown ('The bypass was shown for pings on Qubes OS 4.3.2.'), as a sec item's grounds require; the run details and the CI results are in the bold Testing and verification fold. "
    "Plain folds now quote the run script's lines with their verbatim log output (before, after, normal use) and the CI summary and exit codes per commit; a script check found all 31 fold lines in the r2 script and logs. "
    "(5) Accepted as is. "
    "For the orchestrator: the plan council for this text (RESUBMIT-V3-core-admin-PR-1000-rules-body-plan) ended round 3 blocking on two points about which recorded lines the folds quote (full commands, ping lines); both were fixed in FACTS.md before the text was written, and the clean cut-only round reviewed the result. "
    "style-check pr-body: 0 failures, 2 warnings (W12 possessives on a qube and a person; S6 on the one-sentence disclosure), answered in rules-body/RESPONSES.md. "
    "priority set to maintainer: it answers ben-grande's review.")
tmp = ITEM + ".tmp"
json.dump(it, open(tmp, "w"), indent=1, ensure_ascii=False)
os.replace(tmp, ITEM)
print("updated", ITEM, os.path.getmtime(ITEM))
