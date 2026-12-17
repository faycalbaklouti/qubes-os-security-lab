#!/usr/bin/env python3
import hashlib, json, os
L = "/srv/qubes-lab/runs/completion-20261212"
D = L + "/RESUBMIT-V3-app-linux-usb-proxy-2"
Q = L + "/JUDGE-QUEUE/items"
PF = D + "/proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec"
FX = D + "/PR-65/proof-fix"
PC = L + "/COUNCIL/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof"
MODELS = json.loads("{\"finding\":\"frontend named as backend in the listed Port (QubesOS/qubes-issues#11379): unknown (RESUBMIT-ATTRIB attribution-v1.json has no finding session); failed attach and detach not undone: Claude Opus 5.5 (lane RESUBMIT-V3-app-linux-usb-proxy, 16 Dec); any exception including a paused qube, and the cache set before the call: ben-grande (maintainer review 17 Dec, a person); failed call after a real change, overlapping calls on one port, unplug during a call: GPT 6.3 Astra (plan round 1 of this lane), the uncached-port race: GPT 6.3 Astra (patch round 2); each checked by Claude Opus 5.5 (this lane)\",\"verification\":\"Claude Opus 5.5 (this lane, 17 Dec: TC_30 arms on a build host, live runs on bare-metal Qubes OS 4.3.2 with stock 4.3.6, PR head 227e4ad, this branch and this branch without the hold); earlier runs: Claude Opus 5.5 (lane RESUBMIT-V3-app-linux-usb-proxy; B2B and L4-e2e-net sessions per attribution-v1.json)\",\"code\":\"commit 1 (update after success, the QubesDB hold, the comparison after the call, the one-call-per-port check) and the reworked tests: Claude Opus 5.5 (this lane, /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/out.jsonl, 579 of 579 assistant messages claude-opus-5-5); commit 2: fbe494a by Ben Grande (a person) plus the backend fix written by Claude Opus 5.5 in lane RESUBMIT-V3-app-linux-usb-proxy (attempt-2/out.jsonl); tests 031 to 033 first written there by Claude Opus 5.5; commit-message change for shape round 4 point N3 (message of commit 1 only, trees unchanged, head 1d44ef0 -> a7c7646): Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane, 17 Dec ~18:2xZ)\",\"review\":[\"GPT 6.3 Astra: plan round 1 (blocking, 5 points), patch round 2 (blocking, 1 point), shape round 3 (shrink, 2 removals applied) in this lane, 17 Dec; shape round 4 on the final tree 642897d892276198766e2c2bbf492238a79b32f6: openai/gpt-6.3-astra (actual gpt-6.3-astra), clean, ship; its point N3 fixed in the commit messages, the body and the events reply by Claude Opus 5.5, and that change reviewed by GPT 6.3 Astra (openai/gpt-6.3-astra) in three passes: N3-REVIEW (commit messages and body pass, three cuts in the events reply), N3-REVIEW-2 (one more cut), N3-REVIEW-3 (pass)\",\"GPT 6.3 Astra: prose round 1 on the body (clean)\",\"GPT 6.3 Astra (openai/gpt-6.3-astra): proof-page fix after the pre-judge hold, plan round 1 (blocking, 3 points, answered) and prose round 2 on the page (cut-only, 12 cuts taken, reader clean; one sentence deleted and one sentence de-parenthesized by Claude Opus 5.5, recorded in RESPONSES.md)\",\"earlier: GPT 6.3 Astra shape rounds 1-2, plan rounds 1-3 and prose rounds 1-3 in lane RESUBMIT-V3-app-linux-usb-proxy; original submission reviewed by Claude Opus 5.5 (JQ5-B2B)\",\"ben-grande: maintainer review 17 Dec (a person)\"],\"text\":\"body: Claude Opus 5.5 (prose_writer.py, MODEL.txt claude-opus-5-5), edited before round 1 by Claude Opus 5.5 (this lane: shorter testing fold, lead and disclosure), cut by GPT 6.3 Astra (prose round 1), two restorations and three deletions by Claude Opus 5.5 recorded in RESPONSES.md; disclosure sentence by Claude Opus 5.5 (this lane); N3 change after prose round 1 (one clause of the second bullet narrowed to a port already in the cache): Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane, 17 Dec ~18:2xZ); proof page fix after the pre-judge hold (commit table, case G, gap and disclosure lines; branch-patches regenerated from a7c7646): Claude Opus 5.5 (anthropic/claude-opus-5-5, this lane, 17 Dec ~19:4xZ)\",\"kind judgement\":\"[bug:mid] kept from the original (original judgement unknown); re-checked by Claude Opus 5.5 and GPT 6.3 Astra in the earlier lane (functional bug, no security impact) and by Claude Opus 5.5 in this lane\"}")
def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
FIX = ("Pre-judge hold (automatic round 1, proof page out of date) answered 17 Dec ~19:5xZ by Claude Opus 5.5 (this lane): "
       "branch-patches/ regenerated with git format-patch 9d4e53d..a7c7646 (0001 has the N3 message; git am on 9d4e53d gives trees 86a6ae6f, f23d6ed8, 642897d8); "
       "README commit-table row (cache condition), case G (observed count), gap sentence (wording of the reviewed events reply) and disclosure rewritten; "
       "plan round 1 and cut-only prose round 2 by GPT 6.3 Astra in " + PC + " (RESPONSES.md in both); old/new README, diffs, old patches and old link texts in " + FX + ". "
       "proof points back at the local folder so the page is republished; PROOF_URL is back in body.md, push.md and the three replies, and nothing else in them changed "
       "(body.md and reply-events are byte-identical to the versions N3-REVIEW-3 passed, before placeholder replacement; diffs in " + FX + "/*.diff). "
       "For the judge: check the republished page matches " + FX + "/README.final.md plus the generated models table, that branch-patches/ there match " + FX + "/branch-patches.new/, "
       "and that all five texts got the same new permalink. ")
def common(d, path):
    d["proof"] = PF
    for k in ("proof_published_from", "proof_placeholders_replaced"):
        d.pop(k, None)
    d["body_sha256"] = sha(path)
    rec = d.setdefault("council_record", [])
    if PC not in rec: rec.append(PC)
    d["notes"] = FIX + d.get("notes", "")
main = Q + "/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65.json"
d = json.load(open(main))
assert d["head_commit"] == "a7c7646981f45eea494770b6ef68888299265dd3" and d["tree_hash"] == "642897d892276198766e2c2bbf492238a79b32f6"
assert d["bundle_sha256"] == sha(D + "/PR-65/attached-device-backend-port.bundle")
common(d, d["body_file"])
d["models"] = MODELS
d["push_sha256"] = sha(D + "/PR-65/push.md")
rounds = d["council"]["rounds"]
rounds[2]["result"] = rounds[2]["result"].replace("cross-family review of PR-65/n3-review/ pending", "the change reviewed by GPT 6.3 Astra in N3-REVIEW, N3-REVIEW-2 and N3-REVIEW-3 (pass)")
rounds += [{"item": "RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof", "round": 1, "kind": "plan", "result": "blocking (3 points), answered in RESPONSES.md"},
           {"item": "RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof", "round": 2, "kind": "prose", "result": "clean; cut text taken, 1 reader deletion, 1 de-parenthesized sentence (RESPONSES.md)"}]
d["proof_readme_sha256"] = sha(PF + "/README.md")
json.dump(d, open(main + ".tmp", "w"), indent=1); os.replace(main + ".tmp", main)
print("PR-65", d["body_sha256"], d["proof"])
for r in ("attach", "detach", "events"):
    p = Q + "/RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-reply-%s.json" % r
    e = json.load(open(p))
    common(e, e["body_file"])
    rv = e["models"].setdefault("review", [])
    s = "GPT 6.3 Astra (openai/gpt-6.3-astra): plan round 1 and prose round 2 of the proof page this reply links (" + PC + ")"
    if s not in rv: rv.append(s)
    json.dump(e, open(p + ".tmp", "w"), indent=1); os.replace(p + ".tmp", p)
    print(r, e["body_sha256"], e["proof"])
