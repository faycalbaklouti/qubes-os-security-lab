# PLAN: QubesOS/qubes-issues#11375 (in-place edit of our open issue)

Problem: with IPv6 off (the default), `qubes-iptables` loads the IPv6-enabled ruleset instead of the IPv6-disabled one, because it compares the protocol with `ip6tables` while it is called with `ipv6`. In the #710 live test a net qube with IPv6 off took a global IPv6 address and a default route from its upstream's router advertisements; no downstream IPv6 leak was shown. The current body leads with code names, explains the fix design in Actual behavior, and folds two long traces with lab qube names.

Our open PR QubesOS/qubes-core-agent-linux#710 carries the fix and the reasons for its extra rules. A run of pasteable steps on stock Qubes OS 4.3.2 (15 Dec, earlier rework, never published) lists the loaded IPv6 rules in the default `sys-firewall`; I publish that folder through this lane.

## Options
1. Pointer issue: six headings; steps on the default `sys-firewall` (`qvm-features ... ipv6`, `nft list ruleset ip6`) as run; Actual with the table lines (no `qbs-filter`, forward `policy accept`); Additional information with the cause permalink (qubes-iptables L38 vs L59 at main), the #710 live result in one or two sentences with its limits, the PR link and the two proof pages. No fold.
2. As 1 plus one fold with the #710 before/after lines.
3. Keep the current body and trim.

## Trade-offs
- 1: the visible Actual lines are the observed trace; the RA result is a one-line pointer to a page that has it.
- 2: the #710 trace has lab qube names in verbatim lines.
- 3: keeps design talk that belongs in the PR.

## Maintainers' preference (evidence)
- ben, 12 Dec: the PR carries the explanation.
- D3.3: the title states what the user meets, not the code comparison.

Choice (before round 1): option 1. Title changes: `Qubes with IPv6 disabled load the IPv6-enabled firewall rules [bug:mid]`. Tag unchanged.

## Decision after round 1 (Claude Opus 5.5, 16 Dec)

Option 2 narrowed: one fold with the stock rule listing and the stock net qube's address and route lines from the #710 proof. Title: `With IPv6 disabled, qubes load the firewall rules meant for IPv6 enabled [bug:mid]` (not sys-firewall only; see RESPONSES).
Round 1 (GPT 6.3 Astra) and its answers: /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11375/round-1/RESPONSES.md
