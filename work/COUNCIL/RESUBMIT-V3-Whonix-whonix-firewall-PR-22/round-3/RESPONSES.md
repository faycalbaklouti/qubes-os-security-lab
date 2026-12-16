# RESPONSES, round 3 (shape), RESUBMIT-V3-Whonix-whonix-firewall-PR-22

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra. Tree reviewed: cbcdff60926a05c93a411dfdffef9f6a52c8d89e
(head 2c2501d42dab97ba3fa4eaaf1f2ca2bed972c756), shortstat `5 files changed, 20 insertions(+), 6 deletions(-)`.
Verdict: shrink, 1 blocking point. This was round 3, so no further round runs; the item is held for the orchestrator.

## BLOCKING

1. Remove `nd-router-advert` and `nd-redirect` from the output accept (RFC 4861: hosts don't send router
   advertisements or redirects). Not decided in this lane; held for the orchestrator with both trees ready.
   - For the critic's version: it is a pure removal, it narrows what the restricted modes newly accept, and a
     workstation kernel with forwarding off never sends these two types, so nothing that works today needs them.
   - For the reviewed tree: the five-type rule is the repository's one spelling of "accept ICMPv6 neighbor discovery"
     (workstation input, gateway output, host output, firewall-common input). The host output chain is also a
     non-router and uses the same five types, with the comment "Matches the gateway and workstation firewall
     behavior". A three-type variant would be a fifth spelling of the same rule (C2.1). The 15 Dec plan round of
     the earlier rework asked for the five-type set over a narrower one for the same reason.
   - Alternative tree prepared: branch `rework-3type` in the lane checkout (same three commits; the output rule, the
     order check and the three generated rulesets list `nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert`).
     Its suite results are in ci/suite-results-3type.txt. Either tree needs a round-4 shape review (GRANT-ROUND-4)
     before it can ship.

## NON-BLOCKING

- Smallest fix, ownership, reuse: agreed, no change.
- Tests: the order check stays. The older generic `counter accept` assertion is the maintainers' existing check and
  is left as is (out of scope, as answered in round 2).
- Other behavior: agreed and stated in the fix commit message: timesync-fail-closed now rejects IPv6 non-TCP before
  the per-user gateway exceptions, as it already did for IPv4, and both restricted modes accept outgoing neighbor
  discovery. The live run on Qubes OS 4.3.2 covers packet behavior (proof folder, logs/live-*).
