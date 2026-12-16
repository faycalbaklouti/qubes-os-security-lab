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
