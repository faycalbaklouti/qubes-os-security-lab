# Round 1 responses (plan), robur-coop/qubes-miragevpn#24 - author Claude Opus 5.5

## BLOCKING
1. Title overstates: partly accepted. "IPv4" added. The code path drops every fragmented packet (the reassembled packet is bound to _packet and never used), so "lose" isn't an extrapolation from six samples; the title is "Client qubes lose IPv4-fragmented UDP replies from the tunnel [bug:mid]".
2. Disclosure: accepted, last line.
3. Preference evidence: accepted; PLAN.md links #19, #16, #13 as format precedent, not a maintainer request.

## NON-BLOCKING
1. Cause sentence: accepted, one permalink at the full commit.
2. "Proposed fix: #25": accepted.
3. Remove strikethrough, harness line and old diff: accepted (thread unquoted).
4. One fold with sizes, before/after and the unfragmented control: accepted (ping, small UDP, DNS, HTTP work on both).
5. Keep [bug:mid]: agreed.

Choice: B.
