# Council RESUBMIT-V3-core-agent-linux-3-PR-714, round 3 (prose, QubesOS/qubes-core-agent-linux), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-3-PR-714/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The cause is that qubes-firewall emits `ip6 nexthdr <proto>` for IPv6 rules with `proto=`." WITH "For IPv6 rules with `proto=`, qubes-firewall emits `ip6 nexthdr <proto>`."
- REPLACE "In a deny list with a final `accept` the packet is let out. In an allow list the opposite happens: legitimate UDP packets with such a header are dropped." WITH "A deny list ending in `accept` lets the packet through. An allow list drops legitimate UDP packets with such a header."
- REPLACE "Use `meta l4proto <proto>` instead, which matches the transport protocol after any extension headers, as `network/qubes-ipv6.nft` already does." WITH "Use `meta l4proto <proto>` to match the transport protocol after any extension headers, as `network/qubes-ipv6.nft` already does."
- DELETE "The expected output of `test_003_prepare_rules6` is updated to match."
- REPLACE "This only affects qubes whose net qube has the `ipv6` feature set, which is off by default." WITH "Only qubes whose net qube has `ipv6` enabled are affected. It is off by default."

### Reader

1. **What is this about?** IPv6 firewall rules can match the wrong protocol when a packet carries an extension header. The proposed fix makes the firewall match the transport protocol instead.

2. **What goes wrong today, and for whom?** A compromised qube with root access can bypass protocol-specific deny rules when its net qube has IPv6 enabled. Allow lists can also block legitimate traffic. IPv6 is off by default.

3. **What does the change do?** It replaces `ip6 nexthdr <proto>` with `meta l4proto <proto>` when generating IPv6 rules with `proto=`.

4. **Why this approach?** It matches the transport protocol beyond extension headers and follows the existing approach in `network/qubes-ipv6.nft`.

5. **What would you check or ask before merging?** I'd check how the change handles fragmented IPv6 traffic and whether the regression tests cover both allow and deny rules, with and without extension headers. I'd also check that IPv4 rules are unchanged.

6. **Which sentences would I skim or skip?**

   > On Qubes OS 4.3.2 with the `ipv6` feature set, I showed that UDP and TCP packets carrying an 8-byte Destination Options header passed `drop proto=udp` and `drop proto=tcp dstports=80` rules, while the same packets without the header were blocked.

   > Written with AI assistance: AI models found the bug, wrote the change and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.

7. **Would I open “Testing and verification”?** Yes. The description establishes the bug and explains the fix, but I'd want to see the patched firewall enforce both policies correctly and confirm that ordinary traffic still works.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-3-PR-714/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how the Qubes firewall matches IPv6 packets by protocol. It’s marked as a low-priority security fix.

2. Not stated.

3. It uses `meta l4proto` to match the transport protocol in IPv6 firewall rules.

4. Not stated.

5. I’d check whether IPv6 extension headers cause the current rules to miss packets, which firewall policies are affected, and whether ordinary IPv6 traffic still matches as intended.

6. None. I read the entire title.

7. Yes. I’d want to see the security impact demonstrated before the fix and the same traffic handled correctly afterward.
