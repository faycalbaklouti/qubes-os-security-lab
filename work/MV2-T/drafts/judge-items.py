#!/usr/bin/env python3
import json
import os
import sys

fw_link, dh_link = sys.argv[1], sys.argv[2]
R = "/srv/qubes-lab/runs/completion-20261212"
L = f"{R}/MV2-T"
items = [
    {"id": "MV2-T-mirage-firewall-243-comment", "kind": "comment", "target": "mirage/qubes-mirage-firewall#243",
     "planned": [f"{L}/drafts/mirage__qubes-mirage-firewall__243/comment.md"], "proof": fw_link.replace("README.md", "243.md"),
     "notes": "palainp asked us in the #243 body (13 Dec 13:01Z) whether it resolves #238 in our case. Result: yes for point 1, "
              "tested end to end on bare-metal Qubes OS 4.3.2 (KSM off), main 80bdb884 vs head 9a2b99ed, plus the PR's base as the "
              "reverted arm and main+#243+#244 merged locally. Point 2 of #238 is not part of #243 (he proposes a separate PR); "
              "the comment does not argue about it. Text written by lane MV2-T on Claude Opus 5.5; it still needs the independent "
              "clarity judgement. No push, no review, comment only. Re-read the PR first: if palainp merged or changed the head, "
              "say which head was tested or hold."},
    {"id": "MV2-T-mirage-firewall-244-comment", "kind": "comment", "target": "mirage/qubes-mirage-firewall#244",
     "planned": [f"{L}/drafts/mirage__qubes-mirage-firewall__244/comment.md"], "proof": fw_link.replace("README.md", "244.md"),
     "notes": "palainp asked us in the #244 body (13 Dec 13:13Z) to try the fixes against #239 and asked whether point 3 means a "
              "client may miss a DNS reply while another gets it. The comment reports points 1 and 2 (fixed), and answers the "
              "question from the code plus a harness run (not live): the leak goes firewall-lookup -> client, never client -> "
              "client; very low probability. Point 3 is not fixed by #244 and the comment proposes no patch. Same caveats as the "
              "#243 item."},
    {"id": "MV2-T-mirage-dnshole-14-comment", "kind": "comment", "target": "palainp/qubes-mirage-dnshole#14",
     "planned": [f"{L}/drafts/palainp__qubes-mirage-dnshole__14/comment.md"], "proof": dh_link,
     "notes": "palainp asked in the #14 body (13 Dec 10:25Z): 'Would you mind to test it (or your LLM) and check whether the issue "
              "is now fixed?' Result: both points of #12 fixed, deny and allow-list modes, main 2ea93b74 vs head db3cdc8d on "
              "bare-metal Qubes OS 4.3.2 (KSM off). His removal of the destination check from our anti-spoofing commit is his "
              "call and is not questioned. Our old TCP question on #13 is moot (his PR drops TCP to the resolver with a log line)."},
    {"id": "MV2-T-mirage-firewall-242-close", "kind": "comment", "target": "mirage/qubes-mirage-firewall#242",
     "planned": [f"{L}/drafts/mirage__qubes-mirage-firewall__242/close.md"], "proof": fw_link,
     "notes": "Post only if the #243 and #244 comments went out (their tests passed: see the proof). After posting, close #242 "
              "(state closed, not merged). palainp wrote in #243 that it should supersede #242; #244 covers the unresolved-drop "
              "part of #242. Do not push anything to #242's branch."},
    {"id": "MV2-T-mirage-dnshole-13-close", "kind": "comment", "target": "palainp/qubes-mirage-dnshole#13",
     "planned": [f"{L}/drafts/palainp__qubes-mirage-dnshole__13/close.md"], "proof": dh_link,
     "notes": "Post only if the #14 comment went out (its test passed: see the proof). After posting, close #13. palainp wrote that "
              "#14 should supersede #13 and kept our anti-spoofing commit. JQ-MV2 held MV2-mirage-dnshole-13 (the reply offering a "
              "smaller diff); that held item is now obsolete and should stay unposted."},
]
for it in items:
    it.update({"lane": "MV2-T", "not_before": ""})
    p = f"{R}/JUDGE-QUEUE/items/{it['id']}.json"
    if os.path.exists(p):
        sys.exit(f"exists, not overwriting: {p}")
    with open(p, "w") as fh:
        json.dump(it, fh, indent=1)
    print(p)
