import hashlib
import json
import sys

L = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Kicksecure-open-link-confirmation"
ITEM = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6.json"
R2 = "/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2/round-1"

with open(ITEM) as f:
    d = json.load(f)

body = open(f"{L}/PR-6/body.md", "rb").read()
assert body == open(f"{R2}/cut-body.md", "rb").read(), "body is not the round's cut text"
d["body_sha256"] = hashlib.sha256(body).hexdigest()

if R2 not in d["council_record"]:
    d["council_record"].append(R2)

d["checks"]["plan_body_r2"] = f"{L}/PR-6/PLAN-body-r2.md"
d["checks"]["style_body"] = f"{L}/PR-6/style-body-final.txt"

d["models"]["review"] = [r for r in d["models"]["review"] if "body-r2" not in r] + [
    "GPT 6.3 Astra: prose round 1 of RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2, cut-only with reader test (clean), on the regenerated body after the hold"
]
d["models"]["text"] = (
    "Claude Opus 5.5 via prose_writer.py (writer gate pick, clean context, regenerated 16 Dec after the pre-judge hold from the updated FACTS.md), "
    "edited by Claude Opus 5.5 in this lane before the round (trailer order, testing fold, decisive-lines folds, disclosure sentence), "
    "cut by GPT 6.3 Astra in body-r2 round 1; final body is that cut text byte for byte. Proof README by Claude Opus 5.5. "
    "Earlier bodies (Gemini 4 Neon original, Gemini 4 Carbon L5b edit, the round-3 body of this lane) replaced"
)
d["models"]["verification"] = d["models"]["verification"].rstrip(".") + (
    ". The `--new-window` container case (8th argument case) added and run by Claude Opus 5.5 on 16 Dec after the hold"
)

i = d["notes"].find("Final body = ")
head = d["notes"][:i] if i >= 0 else d["notes"] + " "
d["notes"] = head + (
    "Final body = council RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2 round-1 cut-body.md, byte for byte, no restored facts (RESPONSES.md there). "
    "Hold of 16 Dec (clause about browser options passed on purpose) answered as ORCHESTRATOR-DECISIONS.md asked: the fact is in FACTS.md with a run "
    "(container argument harness, new case `--new-window https://example.org/`: base rc=0 and passed to the browser, this commit rc=1 and browser not called; "
    "proof logs/argument-cases-container.log now has 8 cases, README updated), body regenerated with prose_writer.py, one cut-only round. "
    "Code, commit, tree 85d18851 and title unchanged, so the plan round 1 and shape round 2 still apply. The proof folder changed (README table, harness, container log): publish it again before linking."
)

with open(ITEM, "w") as f:
    json.dump(d, f, indent=1, ensure_ascii=False)
    f.write("\n")
with open(f"{L}/PR-6/queue-item.json", "w") as f:
    json.dump(d, f, indent=1, ensure_ascii=False)
    f.write("\n")
print("ok", d["body_sha256"], len(d["council_record"]))
