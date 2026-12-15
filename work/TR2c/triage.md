# TR2c triage: do these issue bodies claim live/end-to-end results without a trace?

Read live 2026-12-12 (bodies + all comments; no comments on any item; linked PRs read too).

| Item | Tier the body claims | Verdict |
|---|---|---|
| Whonix/whonix-firewall#21 | "tested in Linux network namespaces with real nft ... 95/95 checks pass in container/netns; not booted in a live Whonix VM" | no run needed: harness/container tier, stated plainly; no live claim |
| Whonix/onion-grater#15 | "22/22 unit tests pass, not booted in a live Whonix VM" | no run needed: unit tier stated plainly; live e2e of fix PR #16 is lane D4's job |
| Whonix/anon-gw-anonymizer-config#10 | "unit harness; not booted in a live Whonix VM" | no run needed: unit tier stated plainly |
| Kicksecure/privleap#11 | "verified with targeted unit test; full autopkgtest hit pre-existing unrelated timeouts on both baseline and patched" | no run needed: unit tier stated plainly; no live claim |

Notes
- Linked fix PRs (whonix-firewall#22, onion-grater#16, anon-gw-anonymizer-config#11, privleap#12) also claim only harness/unit tier and carry no proof yet; their end-to-end proof belongs to the PR proof lanes (D4 for onion-grater#16), not to this issue-trace lane.
- Linked diffs at tracker f3f90a5 resolve (HTTP 200 for all four).
- Not a live-claim gap but worth knowing (already noted in TR-issues/PLAN.md): the harness counts (95/95, 22/22) have no published harness log. If the judge wants those backed, that is a harness-log publication task, not an end-to-end run.
- onion-grater#15 point 4 says HS_DESC filtering "broke legitimate clients in testing" without saying which testing; it is a statement about why something was left out, not an impact claim. D4's real-gateway run could confirm or correct it; no edit planned here.
- No qubes, files or runs created on perf2bm, e2e1 or AWS beyond this lane dir.
