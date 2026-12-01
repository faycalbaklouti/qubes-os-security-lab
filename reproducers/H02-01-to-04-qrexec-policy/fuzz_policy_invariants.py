"""
Systematic invariant fuzzer over qrexec.policy.parser token/rule combinations:
Checks whether an explicit top-priority 'deny' rule can ever be bypassed by:
1. Direct evaluation (calling via name, uuid:, @dispvm, @dispvm:name, @dispvm:uuid:, @adminvm, dom0, @default)
2. Ask target collection (collect_targets_for_ask + handle_user_response)
3. JustEvaluate / AssumeYesForAsk evaluation
"""

import asyncio
import sys

UPSTREAM_QREXEC = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-qrexec"
sys.path.insert(0, UPSTREAM_QREXEC)

from test_h02_findings import make_system_info
from qrexec import exc
from qrexec.policy import parser

sys_info = make_system_info()

deny_targets = [
    "dom0",
    "@adminvm",
    "uuid:00000000-0000-0000-0000-000000000000",
    "vault",
    "uuid:007ec3fc-79e1-4bf1-a68f-4aec16504e6e",
    "@dispvm",
    "@dispvm:default-dvm",
    "@dispvm:uuid:856a7012-7bbc-4d44-89ee-06e2a427805e",
    "@dispvm:@tag:untrusted-dvm-tag",
    "@tag:guivm-dom0",
    "@type:AppVM",
    "remote-vault",
]

fallback_rules = [
    "svc * @anyvm * allow",
    "svc * @anyvm @anyvm allow",
    "svc * @anyvm @dispvm allow",
    "svc * @anyvm * ask",
    "svc * @anyvm @anyvm ask",
    "svc * @anyvm @adminvm ask",
]

caller_targets = [
    "dom0",
    "@adminvm",
    "uuid:00000000-0000-0000-0000-000000000000",
    "vault",
    "uuid:007ec3fc-79e1-4bf1-a68f-4aec16504e6e",
    "@dispvm",
    "@dispvm:default-dvm",
    "@dispvm:uuid:856a7012-7bbc-4d44-89ee-06e2a427805e",
    "@default",
    "nonexistent-vm",
    "remote-disposable",
    "remote-vault",
    "untrusted",
]

anomalies = []

for dt in deny_targets:
    for fb in fallback_rules:
        pol = parser.StringPolicy(policy=f"svc * work {dt} deny\n{fb}\n")
        for ct in caller_targets:
            req = parser.Request("svc", "+", "work", ct, system_info=sys_info)
            try:
                res = pol.evaluate(req)
            except exc.AccessDenied:
                continue
            if isinstance(res, parser.AllowResolution):
                try:
                    out = asyncio.run(res.execute())
                    anomalies.append(("DIRECT_ALLOW", dt, fb, ct, res.target, out.replace("\n", " | ")))
                except exc.AccessDenied:
                    pass
            elif isinstance(res, parser.AskResolution):
                for ask_t in res.targets_for_ask:
                    # Check if ask_t actually refers to what dt denied!
                    anomalies.append(("ASK_TARGET", dt, fb, ct, ask_t))

print(f"Total evaluated triples: {len(deny_targets) * len(fallback_rules) * len(caller_targets)}")
# Filter to cases where resolved target overlaps denied target semantically
interesting = []
for item in anomalies:
    kind, dt, fb, ct, resolved = item[:5]
    if dt in ("dom0", "@adminvm", "uuid:00000000-0000-0000-0000-000000000000") and resolved in ("dom0", "@adminvm", "uuid:00000000-0000-0000-0000-000000000000"):
        interesting.append(item)
    elif dt in ("vault", "uuid:007ec3fc-79e1-4bf1-a68f-4aec16504e6e") and resolved in ("vault", "uuid:007ec3fc-79e1-4bf1-a68f-4aec16504e6e"):
        interesting.append(item)
    elif "dispvm" in dt and "default-dvm" in str(resolved):
        interesting.append(item)
    elif dt == "remote-vault" and len(item) > 5 and "remote-vault" in item[5]:
        interesting.append(item)

print(f"Semantic deny-bypass anomalies found: {len(interesting)}")
seen = set()
for it in interesting:
    key = it[:3] + (it[4],)
    if key not in seen:
        seen.add(key)
        print(" ", it[:5])
