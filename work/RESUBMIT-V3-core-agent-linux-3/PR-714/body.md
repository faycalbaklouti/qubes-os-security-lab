A compromised qube with root inside it can get IPv6 packets past the firewall rules that dom0 sets for it and its net qube enforces. It only has to add an extension header. On Qubes OS 4.3.2 with the `ipv6` feature set, I showed that UDP and TCP packets carrying an 8-byte Destination Options header passed `drop proto=udp` and `drop proto=tcp dstports=80` rules, while the same packets without the header were blocked.

For IPv6 rules with `proto=`, qubes-firewall emits `ip6 nexthdr <proto>`. That compares only the Next Header field of the fixed IPv6 header, which holds the extension header's type (60 for Destination Options) rather than the transport protocol. A deny list ending in `accept` lets the packet through. An allow list drops legitimate UDP packets with such a header.

Use `meta l4proto <proto>` to match the transport protocol after any extension headers, as `network/qubes-ipv6.nft` already does.

Only qubes whose net qube has `ipv6` enabled are affected. It is off by default.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with the `ipv6` feature set, first with the released qubes-core-agent 4.3.48 in the firewall qube, then with an RPM built from v4.3.48 plus this change. With `drop proto=udp`, `drop proto=tcp dstports=80`, `accept`, all 4 packets with a Destination Options header reached the qube upstream of the firewall qube before the change and 0 after. With `accept proto=udp dstports=53531`, `drop`, only the 2 plain UDP packets got through before and all 4 after, and an allow list for TCP 443 blocked everything both times. `./run-tests` passes (35 tests), and the updated `test_003_prepare_rules6` fails against the old `firewall.py`. I did not test ICMPv6 rules live, extension headers other than Destination Options, or Debian templates; full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-agent-linux__714-ipv6-l4proto-v3/README.md.

</details>

<details><summary>Decisive lines</summary>

Released 4.3.48:
```
ip6 nexthdr udp reject with icmpv6 admin-prohibited
15:06:42.398872 vif96.0 In  IP6 (flowlabel 0x2d308, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 45994 > 53531: [udp sum ok] UDP, length 10
4 packets captured
```

With this change:
```
meta l4proto udp reject with icmpv6 admin-prohibited
0 packets captured
```

</details>

Written with AI assistance: AI models found the bug, wrote the change and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
