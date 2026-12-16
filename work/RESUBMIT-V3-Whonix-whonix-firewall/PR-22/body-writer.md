In its default full mode, the Whonix-Workstation firewall lets IPv6 UDP and ICMPv6 out, although it rejects IPv4 traffic other than TCP. The output chain is in the inet table and sees both families, but the rule meant to let only TCP leave is `ip protocol != tcp`, which matches IPv4 only. IPv6 non-TCP packets therefore reach the `counter accept` that follows. This affects any workstation with IPv6 on its interface, and a Qubes-Whonix 18 workstation has a link-local address on eth0 out of the box.

Changes

The reject becomes `meta l4proto != tcp`, which matches both families. Right before it, the workstation now accepts the three ICMPv6 neighbor discovery messages a host sends (router solicitation, neighbor solicitation, neighbor advertisement). Without this accept, the new reject would drop the workstation's own neighbor discovery, and IPv6 to the gateway would stop working. I left out router advertisements and redirects because a host must not send them ([RFC 4861 6.2.4](https://www.rfc-editor.org/rfc/rfc4861#section-6.2.4), [8.3](https://www.rfc-editor.org/rfc/rfc4861#section-8.3)). That makes this rule narrower on purpose than the five-type rule in the input chain and in the gateway and host output chains.

The change also reaches two other modes. With `firewall_mode=timesync-fail-closed` or `outgoing_allow_ip_list`, outgoing neighbor discovery is now accepted, where before it hit the final reject. In timesync-fail-closed mode, IPv6 non-TCP from the sdwdate and systemcheck accounts is now rejected, as IPv4 non-TCP already was. `firewall_allow_udp=true` and tunnel mode generate the same ruleset as before.

The tests are in their own commits. Commit 1 lets the existing check accept either form of the reject, commit 2 is the fix, and commit 3 checks that the ND accept, the non-TCP reject and the full-mode accept come in that order. The three example rulesets in `test-output/new/` change with the rule.

<details><summary><strong>Testing and verification</strong></summary>

I ran the dry-run suite the way CI runs it, in a Debian 13 container. It passed 95 of 95 on master and on each commit, and the new order check fails if the fix is reverted or the rules are reordered. On Qubes OS 4.3.2, I installed the stock and fixed 3:19.6-1 packages in turn in a whonix-workstation-18 qube behind a whonix-gateway-18 qube, then sent IPv6 UDP and `ping -6` as the user account. With the stock package, the UDP datagrams and the ICMPv6 echo requests arrived on the gateway's interface to the workstation. With the fix, the sends failed locally with `Operation not permitted`, and only neighbor solicitations and TCP arrived. The workstation still reached check.torproject.org over Tor with the fix, and timesync-fail-closed mode switched to full mode after sdwdate succeeded. I did not run allow-udp or tunnel mode live, since their rulesets are identical, and I did not check whether the packets got past the gateway. Proof: PROOF_URL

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

Mandatory Checklist

- [x] Legal agreements accepted. By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:

Terms of Service, Privacy Policy, Cookie Policy, E-Sign Consent, DMCA, Imprint

Optional Checklist

The following items are optional but might be requested in certain cases.

- [x] I have tested it locally
- [ ] I have reviewed and updated any documentation if relevant
- [x] I am providing new code and test(s) for it

Fixes #21
