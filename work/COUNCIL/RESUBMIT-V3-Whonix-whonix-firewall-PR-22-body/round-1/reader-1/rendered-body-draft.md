In its default full mode, the Whonix-Workstation firewall lets IPv6 UDP and ICMPv6 out, although it rejects IPv4 traffic other than TCP. The inet output chain sees both families, but `ip protocol != tcp` matches only IPv4, so IPv6 non-TCP packets reach the next `counter accept`. This affects any workstation with IPv6 on its interface. Qubes-Whonix 18 has a link-local address on eth0 by default.

The reject becomes `meta l4proto != tcp`, which matches both families. To keep IPv6 working to the gateway, the workstation first accepts the three ICMPv6 neighbor discovery messages a host sends: router solicitation, neighbor solicitation and neighbor advertisement. Hosts must not send router advertisements or redirects ([RFC 4861 6.2.4](https://www.rfc-editor.org/rfc/rfc4861#section-6.2.4), [8.3](https://www.rfc-editor.org/rfc/rfc4861#section-8.3)). This rule is therefore narrower than the five-type rule in the input and gateway and host output chains.

 With `firewall_mode=timesync-fail-closed` or `outgoing_allow_ip_list`, outgoing neighbor discovery now passes instead of hitting the final reject. In timesync-fail-closed mode, IPv6 non-TCP from the sdwdate and systemcheck accounts is now rejected, as IPv4 non-TCP already was. 

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #21

Written with AI assistance: AI models found the bug in a code audit, wrote the patch, the tests and this text, and ran the tests in a Debian container and on Qubes OS 4.3.2, with nothing checked by hand.
