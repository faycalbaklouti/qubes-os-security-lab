# RESPONSES, round 2 (patch), RESUBMIT-V3-Whonix-whonix-firewall-PR-22

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra.
Shortstat against master: before this round `5 files changed, 18 insertions(+), 6 deletions(-)` (head 0d5a16a); after
`5 files changed, 20 insertions(+), 6 deletions(-)` (head 82d4491, tree cbcdff60). The growth is two test lines: the
check now names the full ND rule (blocking point 1). Non-test code is unchanged (+3/-1).

## BLOCKING

1. The order check doesn't check that ND is accepted. Accepted, fixed in the test (outcome a). The critic's mutations
   were right: the pattern stopped at `nd-neighbor-solicit` and `tail` dropped the matched line. The check now greps the
   full ND accept rule as a fixed string and compares the matched line and the two after it with the exact expected
   three lines, so the rule's types and verdict are pinned. New arms `arm-nd-drop` (verdict `drop`) and
   `arm-nd-no-advert` (`nd-neighbor-advert` removed) fail the check, with the earlier base, reverted, swapped and
   below-accept arms (ci/suite-results.txt).
2. Unconditional ND accept in the restricted modes. Rejected with evidence (outcome d), and the effect is now stated in
   the fix commit's message and in the text. Evidence that the project accepts outgoing ND regardless of mode: the
   gateway output chain adds the same rule before its `firewall_mode_detected = full` split
   (whonix-gateway-firewall:342), the host output chain likewise with the comment "Matches the gateway and workstation
   firewall behavior" (whonix-host-firewall:136-141), and the workstation input chain accepts ND in every mode
   (whonix-workstation-firewall:189). The timesync-fail-closed branch explicitly accepts
   `skuid sdwdate ip6 daddr ${GATEWAY_IP6}` and the systemcheck equivalent; without outgoing ND those IPv6 rules can't
   reach the gateway, so on master they only work over IPv4. ND carries no user data and doesn't leave the link. The
   alternative, a `firewall_mode_detected = full && -z outgoing_allow_ip_list` condition around the ND accept, would
   repeat the mode test that the branch below already makes (C3.7) to keep link-layer discovery blocked in modes whose
   own rules need it; no maintainer asked for that. Live checks of both restricted modes are in the proof (blocking 3).
3. Evidence covers rule generation only. Accepted: the live run on Qubes OS 4.3.2 installs the stock and fixed packages
   in a throwaway Whonix-Workstation 18 behind a throwaway Whonix-Gateway 18, with a capture on the gateway's interface
   (stock, fix, stock again), and includes neighbor solicitations and IPv6 TCP leaving, gateway DNS, IPv4 UDP rejection,
   HTTPS over Tor, a timesync-fail-closed run with sdwdate, and an allow-list run. Syntax checks and live results are
   kept apart in FACTS.md and the proof README.

## NON-BLOCKING

- Keep the change in `nft_output()` under the UDP and tunnel controls: agreed.
- Keep the three generated fixtures with the fix: agreed; they equal a fresh dry run apart from container user IDs.
- Keep the three-commit layout: agreed.
- Remove the older `"counter accept"` assertion: rejected (out of scope). It is the maintainers' existing check, not
  part of this bug; the new check doesn't make it wrong.
- Commit 1 wording: accepted ("This lets the test run before and after the IPv6 fix.").
- Commit 2: accepted; the message now leads with the effect in full mode, says "Reject non-TCP traffic of both
  families", and states the restricted-mode ND change in its own sentences. `Fixes #21` stays last (same repository).
- Commit 3 wording: accepted, split into three sentences.
- Style-check results: commit messages are re-checked after the rewording (0 FAIL); shape WARNs are answered in
  SUMMARY.md.
