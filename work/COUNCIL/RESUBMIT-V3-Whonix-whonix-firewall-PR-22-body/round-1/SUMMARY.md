# Council RESUBMIT-V3-Whonix-whonix-firewall-PR-22-body, round 1 (prose, Whonix/whonix-firewall), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 43 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-whonix-firewall-PR-22-body/round-1/cut-body-draft.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The output chain is in the inet table and sees both families, but the rule meant to let only TCP leave is `ip protocol != tcp`, which matches IPv4 only. IPv6 non-TCP packets therefore reach the `counter accept` that follows." WITH "The inet output chain sees both families, but `ip protocol != tcp` matches only IPv4, so IPv6 non-TCP packets reach the next `counter accept`."
- REPLACE "This affects any workstation with IPv6 on its interface, and a Qubes-Whonix 18 workstation has a link-local address on eth0 out of the box." WITH "This affects any workstation with IPv6 on its interface. Qubes-Whonix 18 has a link-local address on eth0 by default."
- REPLACE "Right before it, the workstation now accepts the three ICMPv6 neighbor discovery messages a host sends (router solicitation, neighbor solicitation, neighbor advertisement). Without this accept, the new reject would drop the workstation's own neighbor discovery, and IPv6 to the gateway would stop working." WITH "To keep IPv6 working to the gateway, the workstation first accepts the three ICMPv6 neighbor discovery messages a host sends: router solicitation, neighbor solicitation and neighbor advertisement."
- REPLACE "I left out router advertisements and redirects because a host must not send them" WITH "Hosts must not send router advertisements or redirects"
- REPLACE "That makes this rule narrower on purpose than the five-type rule in the input chain and in the gateway and host output chains." WITH "This rule is therefore narrower than the five-type rule in the input and gateway and host output chains."
- DELETE "The change also reaches two other modes."
- REPLACE "With `firewall_mode=timesync-fail-closed` or `outgoing_allow_ip_list`, outgoing neighbor discovery is now accepted, where before it hit the final reject." WITH "With `firewall_mode=timesync-fail-closed` or `outgoing_allow_ip_list`, outgoing neighbor discovery now passes instead of hitting the final reject."
- DELETE "`firewall_allow_udp=true` and tunnel mode generate the same ruleset as before."
- DELETE "The tests are in their own commits. Commit 1 lets the existing check accept either form of the reject, commit 2 is the fix, and commit 3 checks that the ND accept, the non-TCP reject and the full-mode accept come in that order. The three example rulesets in `test-output/new/` change with the rule."
- REPLACE "I ran the dry-run suite the way CI runs it, in a Debian 13 container. It passed 95 of 95 on master and on each commit, and the new order check fails if the fix is reverted or the rules are reordered." WITH "In a Debian 13 container, all 95 dry-run tests passed on master and each commit using the CI procedure. The new order check fails if the fix is reverted or the rules are reordered."

### Reader

1. The Whonix-Workstation firewall’s default rules let non-TCP IPv6 traffic through because the protocol check only covers IPv4. The patch applies the same restriction to both families while allowing the neighbor discovery messages the workstation needs to reach its gateway.

2. Any workstation with IPv6 on its interface can send IPv6 UDP and ICMPv6 despite the intended restriction. Qubes-Whonix 18 has a link-local IPv6 address on eth0 by default. The text doesn’t establish whether those packets can reach the Internet.

3. It replaces `ip protocol != tcp` with `meta l4proto != tcp` and adds an earlier exception for router solicitation, neighbor solicitation and neighbor advertisement. It also changes what passes in `timesync-fail-closed` and `outgoing_allow_ip_list` configurations.

4. The new protocol check covers both address families. The narrower ICMPv6 exception preserves gateway connectivity without allowing router advertisements or redirects, which a workstation shouldn’t send.

5. I’d check whether allowing neighbor discovery in both restrictive configurations is intentional, particularly in `timesync-fail-closed` mode. I’d also check that IPv6 gateway connectivity still works, other non-TCP IPv6 traffic is rejected, and existing IPv4 and TCP behavior is preserved.

6. I skimmed these sentences:
   - “Hosts must not send router advertisements or redirects ([RFC 4861 6.2.4](https://www.rfc-editor.org/rfc/rfc4861#section-6.2.4), [8.3](https://www.rfc-editor.org/rfc/rfc4861#section-8.3)).”
   - “This rule is therefore narrower than the five-type rule in the input and gateway and host output chains.”
   - “Written with AI assistance: AI models found the bug in a code audit, wrote the patch, the tests and this text, and ran the tests in a Debian container and on Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. The change permits traffic that two restrictive configurations previously rejected. I’d want to see which modes were tested on a live workstation and whether the tests demonstrated both successful neighbor discovery and rejection of unwanted traffic.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-whonix-firewall-PR-22-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This extends the Whonix-Workstation firewall’s outbound filtering to IPv6 traffic other than TCP. The title labels it a low-priority bug fix.

2. The title implies that the workstation firewall currently misses non-TCP IPv6 traffic. The consequences for users and the affected configurations are not stated.

3. Reject outbound non-TCP IPv6 traffic on the workstation.

4. Not stated.

5. Which traffic gets through today? I'd check whether the new rule preserves necessary ICMPv6 traffic and whether ordinary workstation networking still works.

6. None. There's only a title.

7. Yes. I'd want to see which packets passed before the fix and how the new rule affects normal traffic. No testing section is visible in the supplied text.
