# RESPONSES, round 1 (plan), RESUBMIT-V3-Whonix-whonix-firewall-PR-22

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra. Shortstat against master before this round (old head
ce33b36f): `2 files changed, 7 insertions(+), 3 deletions(-)`. Planned revision after this round: see round 2.

## BLOCKING

1. Restricted modes change without tests. Accepted in part (fixed in the owner, no new branch). Intended behaviour,
   now written in PLAN.md and FACTS.md: in timesync-fail-closed mode and with `outgoing_allow_ip_list`, outgoing
   neighbor discovery is accepted (as the gateway and host output chains do in every mode), and IPv6 non-TCP from the
   sdwdate and systemcheck accounts to the gateway is rejected, as IPv4 non-TCP already was; TCP exceptions for those
   accounts and the allow-list are unchanged. Verification: the workstation rulesets of all five modes (full,
   allow-udp, timesync-fail-closed, allow-list, tunnel) are generated base vs fix, diffed and `nft --check`ed; the live
   run loads timesync-fail-closed on the fix and checks that sdwdate succeeds and the restarter moves to full mode;
   the allow-list mode is covered by the ruleset diff only (its rules are TCP-only on both sides). Rejected: keeping
   IPv6 non-TCP open for the time-sync accounts (option D or a carve-out). Those accounts reach Tor over TCP; IPv4
   non-TCP is already rejected for them on master, so the IPv6 hole is the same bug, and no maintainer asked for a
   carve-out.
2. Order test can pass when the reject is ineffective. Accepted (fixed in the owner). The check now requires the two
   lines after the output ND accept to be the dual-stack reject and then the full-mode `counter accept`, so it fails
   when the pair moves below that accept as well as when they swap or when either is missing. Not adopted: extra
   asserts in the timesync and allow-list fixtures; the rules come from the same `else` arm in every non-tunnel mode,
   and the per-mode ruleset diff in the proof shows them, so a second and third copy of the check would test the same
   lines (C3.7, C4.3).
3. Folds omit regression and suite evidence. Accepted: the text plan now has the bold Testing and verification fold,
   then plain folds for the stock run, the patched run, the regression run and the dry-run suite; the full logs on the
   proof page.

## NON-BLOCKING

- Keep the change in the UDP-disabled non-tunnel arm: agreed, as planned.
- Reuse the five-type ND expression inline, explain why it precedes the reject: agreed; the added comment says IPv6
  needs it to reach the gateway. The existing "only tcp can leave" comment is kept; it still states the intent of the
  reject that follows (rewording a maintainer's comment block is beyond the bug, C3.3).
- Transitional assertion: accepted, qualified with `add rule inet filter output`; the IPv4-only comment is updated.
- Regenerate the rulesets: done; the three hand-edited files are compared byte for byte with a fresh dry run of the
  fix in CI's container.
- Keep the full verification list, add allow-udp and tunnel unchanged, record the firewall mode per run: accepted
  (ruleset diff per mode; `whonix_firewall` mode recorded in each live log).
- Prose points (lead with the observed effect, "which packets reach Whonix-Gateway", empty allow-list, no Internet
  implication, keep `[bug:low]`): accepted for FACTS.md and the prose step.
- Commit 3 subject: accepted, `tests: check workstation output rule order`.
- Separate visible description rather than commit 2's body: accepted (three commits, restricted-mode effect needs a
  sentence).

## Choice

B with the three-commit layout, the stronger order check and the restricted-mode verification above.
