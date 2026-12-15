# MV2-mirage-dnshole-13: held (judge JQ-MV2, 2026-12-13T15:27Z)

Nothing was posted on palainp/qubes-mirage-dnshole#13 and the branch was not touched.

## Failed gate: 1, plus the manifest's own precondition
- The manifest said to act only after palainp answers our 12 Dec 13:29Z TCP question. He did not answer in the #13 thread (our reply is still the last word in each review thread).
- Instead he opened https://github.com/palainp/qubes-mirage-dnshole/pull/14 "Fixes #12" on 2026-12-13 10:25Z (last push 13:54Z): "This PR should superseed #13. @faycalbaklouti, the first commit is mostly yours, taken from #13; I've removed the destination address check on the private side ... Regarding point 2 of #12, I've rewritten the logic to make it easier to maintain and improve readability. Would you mind to test it (or your LLM) and check whether the issue is now fixed?" His version drops TCP to the resolver addresses with a warning (what our 13:29Z reply proposed) and decodes every UDP packet to the resolvers before any NAT lookup.
- Offering MV2's smaller diff now would compete with the maintainer's own PR. Not a security-exception case (the problem is fixed his way in #14).

## What would unblock it / next step (for the orchestrator)
- Don't revive this reply. Answer his test request: a lane builds the #14 head reproducibly and reruns MV2's dnshole probes (`/srv/qubes-lab/runs/completion-20261212/MV2/e2e/dh/dnshole_e2e.py`: blocked name from a reused UDP source port, :5353, TCP to the resolvers, spoofed source, ping, HTTP) on bare metal, then posts one short result comment on #14 after the judge review.
- After #14 is confirmed or merged, close #13 with one line pointing to #14.
