# Council RESUBMIT-V3-core-agent-linux-2-PR-710-body, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 35 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-2-PR-710-body/round-1/cut-body-r1.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "As a result, it accepts Router Advertisements from its upstream and takes a global IPv6 address and a default route from them." WITH "It therefore accepts upstream Router Advertisements and takes a global IPv6 address and a default route from them."
- REPLACE "The enabled rules allowed two things until now, and the disabled rules now keep them working:" WITH "The disabled rules retain two behaviours from the enabled rules:"
- REPLACE "They accept established and related input. IPv6 connections the qube opens itself, for example in a VPN tunnel, still get their replies." WITH "They accept established and related input so IPv6 connections the qube opens, including over a VPN, still get replies."
- REPLACE "qubes-ipv6.nft now removes the qbs-filter table if it was loaded before. Without that, its drop policy would stay after the enabled rules load." WITH "qubes-ipv6.nft removes any existing qbs-filter table so its drop policy doesn't survive enabling IPv6."
- REPLACE "A separate commit adds a unit test that checks which rule files qubes-iptables loads with and without the IPv6 QubesDB keys." WITH "A separate unit test commit checks which rules qubes-iptables loads with and without the IPv6 QubesDB keys."
- REPLACE "I tested on Qubes OS 4.3.2 with three qubes in a chain: a client qube, then a net qube with IPv6 off, then an uplink qube that sends Router Advertisements." WITH "On Qubes OS 4.3.2, I tested a client behind a net qube with IPv6 off and an uplink sending Router Advertisements."
- REPLACE "With the official 4.3.48 package, and with my own build of v4.3.48 without the fix, the net qube had the IPv6-enabled rules and took a global address and a default route from the advertisements." WITH "With both the official 4.3.48 package and my unpatched v4.3.48 build, the net qube loaded the IPv6-enabled rules and took a global address and a default route from the advertisements."

### Reader

1. A mismatch introduced during the switch to nftables makes qubes load the IPv6-enabled firewall rules even when IPv6 is off. The PR fixes the mismatch and preserves some behavior users may have come to rely on.

2. Qubes with IPv6 disabled, the default, accept upstream Router Advertisements and configure a global IPv6 address and default route. This affects users who expect those qubes to ignore IPv6 network configuration.

3. It changes the comparison from `ip6tables` to `ipv6`, restores the disabled rules, allows replies to outgoing IPv6 connections, and keeps the custom chains available. It also removes the leftover drop policy when enabling IPv6 and adds a test for rule selection.

4. The comparison needs to match what `start()` receives. Keeping established and related input avoids breaking outgoing IPv6 connections, including over VPNs. Keeping the custom chains lets existing user rules load.

5. I'd settle what “IPv6 off” is supposed to guarantee before merging. Should it allow replies to connections the qube initiates, given that the old disabled rules didn't? I'd also check that switching IPv6 on and off works without rebooting and that existing firewall customization scripts still run.

6. I skimmed these sentences:
   - “A separate unit test commit checks which rules qubes-iptables loads with and without the IPv6 QubesDB keys.”
   - “Written with AI assistance: AI models found the bug in an automated audit, wrote the fix, the test and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.”

7. Yes. The trace headings suggest the Router Advertisement case was tested. I'd open the verification section to see whether the VPN exception, custom chains and transition back to IPv6 enabled were tested too.
