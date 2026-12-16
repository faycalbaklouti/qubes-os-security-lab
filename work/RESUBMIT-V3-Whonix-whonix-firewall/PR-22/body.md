In its default full mode, the Whonix-Workstation firewall lets IPv6 UDP and ICMPv6 out, although it rejects IPv4 traffic other than TCP. The inet output chain sees both families, but `ip protocol != tcp` matches only IPv4, so IPv6 non-TCP packets reach the next `counter accept`. This affects any workstation with IPv6 on its interface. Qubes-Whonix 18 has a link-local address on eth0 by default.

The reject becomes `meta l4proto != tcp`, which matches both families. To keep IPv6 working to the gateway, the workstation first accepts the three ICMPv6 neighbor discovery messages a host sends: router solicitation, neighbor solicitation and neighbor advertisement. Hosts must not send router advertisements or redirects ([RFC 4861 6.2.4](https://www.rfc-editor.org/rfc/rfc4861#section-6.2.4), [8.3](https://www.rfc-editor.org/rfc/rfc4861#section-8.3)). This rule is therefore narrower than the five-type rule in the input and gateway and host output chains.

 With `firewall_mode=timesync-fail-closed` or `outgoing_allow_ip_list`, outgoing neighbor discovery now passes instead of hitting the final reject. In timesync-fail-closed mode, IPv6 non-TCP from the sdwdate and systemcheck accounts is now rejected, as IPv4 non-TCP already was. 

<details><summary><strong>Testing and verification</strong></summary>

In a Debian 13 container, all 95 dry-run tests passed on master and each commit using the CI procedure. The new order check fails if the fix is reverted or the rules are reordered. On Qubes OS 4.3.2, I installed the stock and fixed 3:19.6-1 packages in turn in a whonix-workstation-18 qube behind a whonix-gateway-18 qube, then sent IPv6 UDP and `ping -6` as the user account. With the stock package, the UDP datagrams and the ICMPv6 echo requests arrived on the gateway's interface to the workstation. With the fix, the sends failed locally with `Operation not permitted`, and only neighbor solicitations and TCP arrived. The workstation still reached check.torproject.org over Tor with the fix, and timesync-fail-closed mode switched to full mode after sdwdate succeeded. I did not run allow-udp or tunnel mode live, since their rulesets are identical, and I did not check whether the packets got past the gateway. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/Whonix__whonix-firewall__22-rework/README.md

</details>

<details><summary>Decisive lines</summary>

```
# stock, workstation (user)
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): sent 3 datagrams (no local error)
# stock, gateway's interface to the workstation
IPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 UDP dport=9999 marker=yes
IPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 ICMPv6 echo-request
sniffer: done, 27 IPv6 packets arrived

# fix, workstation (user)
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): send rejected locally: [Errno 1] Operation not permitted
  icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } counter packets 6 bytes 432 accept
  meta l4proto != tcp counter packets 10 bytes 920 reject
# fix, gateway: only nd-neighbor-solicit and TCP dport=9050
sniffer: done, 14 IPv6 packets arrived

# fix, normal use
{"IsTor":true,...}
200
```

</details>

Fixes #21

Written with AI assistance: AI models found the bug in a code audit, wrote the patch, the tests and this text, and ran the tests in a Debian container and on Qubes OS 4.3.2, with nothing checked by hand.
