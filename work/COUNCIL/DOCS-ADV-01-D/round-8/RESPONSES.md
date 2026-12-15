# Round 8, part D: answers (folder 03-community-vpn-guides-leaks)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:00 to 22:30 UTC. GPT 6.3 Astra returned an empty answer and Gemini 4 Carbon timed out, so the round is incomplete; Gemini 4 Neon's points are answered here.

## Blocking point

| # | Point | Outcome |
|---|---|---|
| 1 | VPN 02 model line and the README model line point to `verification/adversarial-review/` for the third-pass reviewers, but that folder has no record of the 9 December expansion. | Fixed. VPN 02: "The [first-pass review], the [second-pass ledger] and the [report of the third pass](../../verification/verified-patches/expansion/coverage-ledgers/e5-forum-guides-23topics-report.md) record these models." README: "The [report of that pass] records its reviewers, and the [review ledgers] name the models of the other audit passes." The e5 report says both third-pass reviews were by `anthropic/claude-fable-5-2` and `google/gemini-4-carbon`. |

## Non-blocking points

- VPN 01, #38632 cell, a dangling "also": now "Otherwise it is the strongest of the four: its own firewall table in the VPN qube is backed by dom0 firewall rules that allow only the VPN server." (the guide's section on the same page).
- VPN 02, three identifiers in one sentence: now "`tunnel-restrict-firewall` sets the forward chain of the IPv4 filter table to a drop policy." README: "Its `core-vpn`, from the 4.1 era, has no kill switch in the forward chain for `eth0`."
- VPN 03, "They have the same limits": now "Their limits are a dummy tunnel, the nuances of group 0 and of IPv6-only uplinks, and no production soak with a real WireGuard or OpenVPN."
- VPN 02, "labelled": now "labeled".
- VPN 02, the code-execution paragraph: reordered as on the other pages ("The analysis covers bugs in ... Some of them can let unwanted network packets through when a rule or a tunnel changes.").
- README, "had one live test": now "One live test also covered the WireGuard gateway."
