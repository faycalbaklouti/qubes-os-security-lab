import json, os, hashlib, shutil, datetime
R = "/srv/qubes-lab/runs/completion-20261212"
L = R + "/EXP-U56-F01-WRITER-A2"
f = R + "/JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json"
V = R + "/JUDGE-QUEUE/verdicts/EXP-U56-F01-WRITER-A2.json"
P = L + "/planned/xen-fred-eretu-mail.txt"
OLD = "db23e21121bfb19c31b4ef97969c757319f76864f4619b9994bb7750bcae70fc"
NEW = "61b37e659247a39f482543e5b8cab1fce6080c615f05bc90dd586cc100db5d9e"
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
assert hashlib.sha256(open(P, "rb").read()).hexdigest() == NEW
d = json.load(open(f, encoding="utf-8"))
assert d["text_sha256"] == OLD, d["text_sha256"]
assert d["target"] == "xen-devel@lists.xenproject.org"
backup = L + "/queue-item.prev-" + now.replace(":", "").replace("-", "") + "-before-route.json"
shutil.copy2(f, backup)
d["target"] = "security@xenproject.org"
d["headers"]["To"] = ["security@xenproject.org"]
d["headers"]["Cc"] = []
d["text_sha256"] = NEW
d["mail_sha256"] = NEW
d["council_last_artifact_matches_text"] = False
d["route_change"] = {
  "at": now,
  "decision": L + "/ORCHESTRATOR-DECISIONS.md, 2026-12-17 01:45Z (user, 17 Dec: \"you can send to security but remind that there is no embargo and repo is public\")",
  "answers_verdict": V + " (JQ-MAIL-XEN-U56-R, 2026-12-17T01:55Z, hold: route only)",
  "text_sha256_before": OLD,
  "original_before": P + ".before-route-db23e211",
  "text_sha256_after": NEW,
  "diff_vs_council_round4": L + "/route-change-vs-round4.txt",
  "changed": "Headers: To xen-devel@lists.xenproject.org and the six Cc lines became To: security@xenproject.org with no Cc. Text: the first sentence of the public-status paragraph (\"This research is public from the start, so the report goes to the list and to the security team at the same time.\") became \"There is no embargo. I've already published the finding, its proof and the rest of my audit in a public GitHub repository.\", and the paragraph, with its proof-page sentence and link unchanged, moved from after the fourth body paragraph to right after the first. Nothing else changed.",
  "cc_decision": "No Cc. The decision sends Xen security reports to security@xenproject.org alone, as rule 1 of Xen's AGENTS.md asks (staging, read 17 Dec: \"A possible security issue goes to security@xenproject.org first, and nowhere else.\"), and the four XEN-KITS reports of 16 Dec went with no Cc; the security team decides whom to involve. So Jan Beulich, Andrew Cooper, Roger Pau Monn\u00e9, Teddy Astie and Marek Marczykowski-G\u00f3recki are no longer in Cc.",
  "council": "No new prose round: the decision allows exactly this change after a mail's last prose round and has the mail judge check the diff against that round's input.",
  "style_check": "style-check --kind mail --repo xen-project/xen on the final bytes: 0 failures, 1 warning (S6 on the one-line Models used line, unchanged); INFO items only otherwise, none on the two new sentences.",
  "writer": "Claude Opus 5.5 (anthropic/claude-opus-5-5), this lane"
}
old_fu = "qubes-issues: decide on a short Qubes OS R4.4 pointer issue only after the xen-devel archive link exists and the Xen team has answered (plan decision 7a)."
assert old_fu in d["follow_ups"]
d["follow_ups"] = [("qubes-issues: decide on a short Qubes OS R4.4 pointer issue only after the Xen security team has answered (plan decision 7a; the report now goes to security@xenproject.org alone, so there will be no xen-devel archive link)." if x == old_fu else x) for x in d["follow_ups"]]
d["model_record"] += " Route change (17 Dec): the header change and the two new sentences by Claude Opus 5.5 (this lane); no critic round, as the 01:45Z decision allows."
entry = ("ROUTE CHANGE " + now + " (answers the 01:55Z route hold): after the last prose round (A2 round 4, sha256 de38f03e) and the PROOF_URL substitution, the only bytes that changed are the To/Cc headers (now To: security@xenproject.org, no Cc) and the public-status paragraph, whose first sentence became \"There is no embargo. I've already published the finding, its proof and the rest of my audit in a public GitHub repository.\" and which moved, with its proof-page sentence and link unchanged, to right after the first paragraph, exactly the change the orchestrator decision of 2026-12-17 01:45Z allows (route_change has the diff against round 4 and the Cc reason; new sha256 61b37e65...). "
         "This replaces the xen-devel route and the Cc list in the entries below. ")
d["notes"] = entry + d["notes"]
d["updated"] = now
tmp = f + ".tmp"
json.dump(d, open(tmp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
os.replace(tmp, f)
d2 = json.load(open(f, encoding="utf-8"))
print("updated", d2["updated"], "backup", backup)
print("target", d2["target"]); print("headers", json.dumps(d2["headers"], ensure_ascii=False))
print("mail_sha256", d2["mail_sha256"], "text_sha256", d2["text_sha256"])
print("item mtime", os.path.getmtime(f), "> verdict mtime", os.path.getmtime(V), os.path.getmtime(f) > os.path.getmtime(V))
print("notes head:", d2["notes"][:900])
