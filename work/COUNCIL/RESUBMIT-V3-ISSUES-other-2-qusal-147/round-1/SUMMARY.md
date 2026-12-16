# Council RESUBMIT-V3-ISSUES-other-2-qusal-147, round 1 (prose, ben-grande/qusal), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qusal-147/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- DELETE "There are four problems."
- REPLACE "As you noted in #148, a check can't stop `sys-wireguard` from naming a different single endpoint. It only keeps the rule to one host and one port." WITH "As you noted in #148, a check limits the rule to one host and one port but can't stop `sys-wireguard` from choosing another endpoint."
- REPLACE "I found this by reading the code." WITH "Code review only."
- REPLACE "It is not in #148 because you recommended a filtering proxy in Debian and Fedora instead." WITH "#148 omits this because you recommended a filtering proxy in Debian and Fedora instead."
- REPLACE "When the WireGuard config has no `DNS=` line," WITH "Without a `DNS=` line in the WireGuard config,"
- REPLACE "The `sys-audio` and `sys-usb` policies don't allow the `admin.Events` for the `audiovm` property (`property-pre-set`, `property-set`, `property-pre-reset`, `property-reset`). So the audio qube doesn't get them." WITH "The `sys-audio` and `sys-usb` policies prevent the audio qube from receiving `admin.Events` for `audiovm` (`property-pre-set`, `property-set`, `property-pre-reset`, `property-reset`)."
- REPLACE "I ran only items 1 and 3. The steps below are for item 3." WITH "Only items 1 and 3 were tested. The steps cover item 3."
- REPLACE "Only DNS from client qubes is dropped, because there is no DNS server to forward it to." WITH "Only DNS from client qubes is dropped because no DNS server is configured."
- REPLACE "These come from a bare-metal Qubes OS 4.3.2 run that used a dummy `wg0` instead of a real tunnel." WITH "The bare-metal Qubes OS 4.3.2 run used a dummy `wg0` instead of a real tunnel."

### Reader

1. This issue tracks four problems in qusal involving WireGuard firewall rules, SSH agent access and audio qube policies. PR #148 addresses three of them. SSH agent filtering remains open.

2. WireGuard users can get a firewall rule that allows traffic to every host, or a script failure with an IPv6 endpoint. Without a `DNS=` line, client qubes lose all new connections through the tunnel. An SSH client qube can change the shared agent’s state for every client. The audio qube misses `audiovm` property events; the user-visible consequence isn't stated.

3. PR #148 limits the firewall rule to one host and one port. It also fixes the missing-DNS and audio policy problems, but how it fixes those two isn't stated. It leaves SSH agent filtering out.

4. Endpoint validation limits how broad a rule `sys-wireguard` can request, although it still chooses the destination. The maintainer recommended handling SSH agent filtering through a proxy in Debian and Fedora. The reasoning behind the other two fixes isn't stated.

5. I'd check that valid IPv6 endpoints work, that a missing `DNS=` line blocks only DNS, and that the audio qube receives the intended events without gaining access to unrelated ones. I'd also ask how to reproduce the tunnel test from the supplied configuration, which has no peer or route.

6. I would have skimmed these sentences:
   - “As you noted in #148, a check limits the rule to one host and one port but can't stop `sys-wireguard` from choosing another endpoint.”
   - “Written with AI assistance: AI models found these bugs, ran items 1 and 3 on Qubes OS 4.3.2 and wrote this text, without a manual re-run.”

7. There’s no “Testing and verification” section in the rendered issue. I'd open “Decisive lines” to see whether the traces show traffic passing with the corrected rules, since the visible comparison only shows what happens with no qusal rules loaded.
