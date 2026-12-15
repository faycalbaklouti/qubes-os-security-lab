#!/usr/bin/env python3
# Writes JUDGE-QUEUE/items/EXP-U41-02-FABLE.json on the lab host from the staged lane files.
import hashlib, json, os, sys
R = "/srv/qubes-lab/runs/completion-20261212"
D = R + "/EXP-U41-02-FABLE"
info = json.load(open(sys.argv[1]))
def sha(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()
planned = [D + "/series/" + f for f in sorted(os.listdir(D + "/series"))] + [D + "/REPORT.txt"]
item = {
    "id": "EXP-U41-02-FABLE",
    "lane": "EXP-U41-02-FABLE",
    "kind": "mail",
    "target": "new thread on intel-wired-lan@lists.osuosl.org and netdev@vger.kernel.org (the series), then one private mail to the two igb maintainers with security@kernel.org in Cc (the report with the test scripts)",
    "channel": info["channel"],
    "tag": "[sec:low]",
    "security_grounds": info["security_grounds"],
    "planned": planned,
    "planned_sha256": {os.path.relpath(p, D): sha(p) for p in planned},
    "tree": "b4085f3dfdf89999fdbc2fb1269a233d0e1f235a",
    "base": info["base"],
    "branch": info["branch"],
    "commits": info["commits"],
    "bundle": D + "/igb-vf-mac-filters.bundle",
    "bundle_sha256": sha(D + "/igb-vf-mac-filters.bundle"),
    "proof": "",
    "proof_published_from": info["proof_published_from"],
    "tracker_note_published_from": info["tracker_note_published_from"],
    "private_not_for_publication": D + "/proof-private",
    "plan": D + "/PLAN.md",
    "summary": D + "/SUMMARY.md",
    "council": [R + "/COUNCIL/EXP-U41-02-FABLE/round-%d" % n for n in range(1, info["last_round"] + 1)],
    "council_result": info["council_result"],
    "not_before": "",
    "supersedes": [
        "EXP-U41-igb-vf-mac-filter-rfc (held; patch and text by Gemini 4 Neon)",
        "EXP-U41-ver-igb-vf-mac-filter-rfc-mail (held; written by Gemini or during the verifier's GPT 6.3 Astra span)",
    ],
    "models": info["models"],
    "disclosure_line": info["disclosure_line"],
    "style_check": info["style_check"],
    "recheck": info["recheck"],
    "notes": info["notes"],
}
out = R + "/JUDGE-QUEUE/items/EXP-U41-02-FABLE.json"
json.dump(item, open(out, "w"), indent=1)
print(out)
print(json.dumps(item["planned_sha256"], indent=1))
