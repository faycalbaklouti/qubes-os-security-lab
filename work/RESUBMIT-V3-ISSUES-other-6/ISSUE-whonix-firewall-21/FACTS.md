# FACTS: Whonix/whonix-firewall#21 (bug:low)

- What the user sees: in a Whonix-Workstation qube, outgoing IPv6 UDP and ICMPv6 Echo Requests sent by `user` leave the qube, while IPv4 UDP is rejected locally with `[Errno 1] Operation not permitted`.
- Cause: `whonix-workstation-firewall` puts its rules in `table inet filter`, but the output rule meant to reject everything except TCP is `ip protocol != tcp`, which matches IPv4 packets only, so IPv6 packets skip it and reach the accept that follows. Permalink: https://github.com/Whonix/whonix-firewall/blob/919cbd6973baddadbe5de26a5b292d3c031c22db/usr/bin/whonix-workstation-firewall#L396
- Who and when: tested on a `whonix-workstation-18` clone (Debian 13.5, nftables 1.1.3-1) on Qubes OS 4.3.2 with `whonix-firewall` 3:19.6-1 built from 919cbd69. On that workstation IPv6 was on by default (`net.ipv6.conf.eth0.disable_ipv6 = 0`, link-local address on eth0). For the capture, the test turned on IPv6 on the gateway's downstream interface; the gateway's default was not established.
- What was seen (base build): 3 IPv6 UDP datagrams and 2 ICMPv6 Echo Requests, all to the link-local multicast address ff02::1, were captured on the Whonix-Gateway's vif for the workstation; the IPv4 UDP control to the gateway was rejected locally.
- Limit: the capture shows arrival at the gateway's interface only. No forwarding past the gateway and no anonymity loss were shown.
- Commands a maintainer can run as written (in the workstation): as `user`, `ping -6 -c 2 ff02::1%eth0` (on the base build: "2 packets transmitted, 0 received", no local error); then `sudo nft list chain inet filter output`: the `ip protocol != tcp` counter did not count the IPv6 packets (it went from 0 to 1, the 1 being the IPv4 control). The gateway capture used a small AF_PACKET sniffer script; the procedure is on the proof page.
- Expected: the workstation firewall rejects non-TCP IPv6 output the same way it rejects non-TCP IPv4 output (apart from IPv6 neighbor discovery).
- Decisive lines (verbatim, logs/before-base.log of the proof):
  ```
  net.ipv6.conf.eth0.disable_ipv6 = 0
  IPv6 UDP to ff02::1 (link-local all-nodes multicast): sent 3 datagrams to ff02::1%eth0 port 9999 (no local error)
  IPv4 UDP to gateway port 9999 (IPv4 control): send rejected locally: [Errno 1] Operation not permitted
  00:27:06 vif20.0 IPv6 UDP fe80::216:3eff:fe5e:6c00 -> ff02::1 sport=54878 dport=9999 marker=yes
  00:27:06 vif20.0 IPv6 ICMPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 type=128 marker=no
  sniffer: done, 5 matching packets
  		ip protocol != tcp counter packets 1 bytes 95 reject with icmp port-unreachable
  ```
  (the capture printed the UDP line three times and the ICMPv6 line twice; quoting one of each is fine if the fold says so, or quote all five)
- Workaround: none; IPv6 can be turned off in the workstation (`sysctl -w net.ipv6.conf.all.disable_ipv6=1`), which the test itself did after each run.
- Affected: whonix-firewall master at 919cbd69 (3:19.6-1); earlier versions not checked.
- Proposed fix: our open PR Whonix/whonix-firewall#22 (`meta l4proto != tcp`, ICMPv6 neighbor discovery accepted first). Say "proposed".
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md
- Kind bug:low, no security-grounds paragraph.
- Form: plain paragraphs, no headings, one plain <details> fold.
- Disclosure (last line, exactly): Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
