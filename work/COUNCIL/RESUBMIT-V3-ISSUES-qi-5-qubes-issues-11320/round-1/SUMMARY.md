# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320, round 1 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "That interface can be a VPN tunnel interface, a container bridge, or a second network card, for example when Ethernet and Wi-Fi are both connected in sys-net." WITH "Examples include a VPN tunnel, a container bridge or a second network card."
- REPLACE "This happens in the default configuration, in sys-net, sys-firewall or a VPN qube." WITH "This happens by default in sys-net, sys-firewall or a VPN qube."
- REPLACE "Interfaces of downstream qubes (vif*) are filtered as expected." WITH "Downstream interfaces (vif*) are filtered."
- DELETE "They add a dummy interface and a packet counter in sys-firewall, then ping an address behind that interface from sys-net."
- REPLACE "The counter shows that all 3 pings were forwarded out of wg_test0:" WITH "All 3 pings went out of wg_test0:"
- REPLACE "Cause, as worked out in the comments below:" WITH "Cause:"
- REPLACE "Those keep container bridges and NetworkManager shared hotspots working, and a fix must keep them working." WITH "A fix must preserve their support for container bridges and NetworkManager shared hotspots."
- REPLACE "The ping gets no reply because nothing answers behind the dummy interface. The counter is what matters." WITH "Nothing behind the dummy interface replies, so check the counter."
- REPLACE "The source address on wg_test0 is sys-firewall's own, 10.200.0.1, because of the masquerade rule." WITH "Masquerading sets the source on wg_test0 to sys-firewall’s address, 10.200.0.1."

### Reader

1. A net qube can forward unsolicited traffic from its uplink into a VPN tunnel, container network or second physical network. The report demonstrates this on sys-firewall using a dummy interface and a packet counter.

2. Users whose net qubes have additional network interfaces can have traffic from an untrusted upstream network forwarded into those networks. Downstream qubes remain protected. The test shows packets leaving the interface, not whether a destination received them.

3. The linked fix makes the `qubes` forward chain drop packets by default. It allows forwarding from downstream qubes, NetworkManager shared hotspots and local bridges.

4. The existing exemption for all non-`vif` interfaces is too broad. Narrowing it preserves the container and hotspot support introduced for #3644 and #8222.

5. I'd check that established connections still receive replies, ordinary VPN routing works, and both earlier fixes still work. I'd also want to see the same counter stay at zero with the patch applied. The proof link still says `PROOF_URL`.

6. I skimmed these sentences:
   - “This happens by default in sys-net, sys-firewall or a VPN qube.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the run” to see whether it includes a patched result. The visible counter already establishes the stock behavior.
