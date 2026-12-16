Title: Workstation firewall does not reject non-TCP IPv6 output

In a Whonix-Workstation qube, IPv6 UDP and ICMPv6 Echo Requests sent by `user` leave the qube, while IPv4 UDP is rejected locally with `Operation not permitted`. The workstation firewall puts its rules in `table inet filter`, but the output rule that should reject everything except TCP is `ip protocol != tcp` (https://github.com/Whonix/whonix-firewall/blob/919cbd6973baddadbe5de26a5b292d3c031c22db/usr/bin/whonix-workstation-firewall#L396). That expression matches IPv4 packets only, so IPv6 packets skip it and reach the accept that follows.

To reproduce, in the workstation as `user`:

```
ping -6 -c 2 ff02::1%eth0
sudo nft list chain inet filter output
```

Expected: the ping fails locally the way IPv4 UDP does, and the `ip protocol != tcp` counter goes up by two.

Actual: "2 packets transmitted, 0 received" with no local error, and the counter does not count the IPv6 packets.

I think the rule should be `meta l4proto != tcp`, with ICMPv6 neighbor discovery accepted before it so the link keeps working; that is the proposed change in #22. There is no workaround apart from turning IPv6 off in the workstation (`sysctl -w net.ipv6.conf.all.disable_ipv6=1`). I saw this on master at 919cbd69 (3:19.6-1) and did not check earlier versions.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a whonix-workstation-18 clone (Debian 13.5, nftables 1.1.3-1) on Qubes OS 4.3.2 with whonix-firewall 3:19.6-1 built from 919cbd69. IPv6 was on by default in the workstation; for the capture I turned it on on the gateway's downstream interface, and I did not establish what the gateway's default is. On the Whonix-Gateway's vif for the workstation I captured 3 IPv6 UDP datagrams and 2 ICMPv6 Echo Requests, all to ff02::1, while the IPv4 UDP control to the gateway was rejected locally. The capture shows arrival at the gateway's interface only; I did not test forwarding past the gateway and did not show any anonymity loss. Procedure, sniffer script and full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md

Decisive lines from logs/before-base.log (the capture printed the UDP line three times and the ICMPv6 line twice; one of each shown):

```
net.ipv6.conf.eth0.disable_ipv6 = 0
IPv6 UDP to ff02::1 (link-local all-nodes multicast): sent 3 datagrams to ff02::1%eth0 port 9999 (no local error)
IPv4 UDP to gateway port 9999 (IPv4 control): send rejected locally: [Errno 1] Operation not permitted
00:27:06 vif20.0 IPv6 UDP fe80::216:3eff:fe5e:6c00 -> ff02::1 sport=54878 dport=9999 marker=yes
00:27:06 vif20.0 IPv6 ICMPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 type=128 marker=no
sniffer: done, 5 matching packets
		ip protocol != tcp counter packets 1 bytes 95 reject with icmp port-unreachable
```
</details>

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
