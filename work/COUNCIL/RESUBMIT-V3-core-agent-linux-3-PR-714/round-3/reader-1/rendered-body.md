A compromised qube with root inside it can get IPv6 packets past the firewall rules that dom0 sets for it and its net qube enforces. It only has to add an extension header. On Qubes OS 4.3.2 with the `ipv6` feature set, I showed that UDP and TCP packets carrying an 8-byte Destination Options header passed `drop proto=udp` and `drop proto=tcp dstports=80` rules, while the same packets without the header were blocked.

For IPv6 rules with `proto=`, qubes-firewall emits `ip6 nexthdr <proto>`. That compares only the Next Header field of the fixed IPv6 header, which holds the extension header's type (60 for Destination Options) rather than the transport protocol. A deny list ending in `accept` lets the packet through. An allow list drops legitimate UDP packets with such a header.

Use `meta l4proto <proto>` to match the transport protocol after any extension headers, as `network/qubes-ipv6.nft` already does. 

Only qubes whose net qube has `ipv6` enabled are affected. It is off by default.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the change and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
