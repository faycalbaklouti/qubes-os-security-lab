1. **What is this about?** IPv6 firewall rules can match the wrong protocol when a packet carries an extension header. The proposed fix makes the firewall match the transport protocol instead.

2. **What goes wrong today, and for whom?** A compromised qube with root access can bypass protocol-specific deny rules when its net qube has IPv6 enabled. Allow lists can also block legitimate traffic. IPv6 is off by default.

3. **What does the change do?** It replaces `ip6 nexthdr <proto>` with `meta l4proto <proto>` when generating IPv6 rules with `proto=`.

4. **Why this approach?** It matches the transport protocol beyond extension headers and follows the existing approach in `network/qubes-ipv6.nft`.

5. **What would you check or ask before merging?** I'd check how the change handles fragmented IPv6 traffic and whether the regression tests cover both allow and deny rules, with and without extension headers. I'd also check that IPv4 rules are unchanged.

6. **Which sentences would I skim or skip?**

   > On Qubes OS 4.3.2 with the `ipv6` feature set, I showed that UDP and TCP packets carrying an 8-byte Destination Options header passed `drop proto=udp` and `drop proto=tcp dstports=80` rules, while the same packets without the header were blocked.

   > Written with AI assistance: AI models found the bug, wrote the change and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.

7. **Would I open “Testing and verification”?** Yes. The description establishes the bug and explains the fix, but I'd want to see the patched firewall enforce both policies correctly and confirm that ordinary traffic still works.
