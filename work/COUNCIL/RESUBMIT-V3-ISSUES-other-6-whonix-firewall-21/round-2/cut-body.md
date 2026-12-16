In a Whonix-Workstation qube, IPv6 UDP and ICMPv6 Echo Requests sent by `user` leave the qube, while IPv4 UDP is rejected locally with `Operation not permitted`. In `table inet filter`, the workstation firewall uses `ip protocol != tcp` to reject non-TCP output (https://github.com/Whonix/whonix-firewall/blob/919cbd6973baddadbe5de26a5b292d3c031c22db/usr/bin/whonix-workstation-firewall#L396). It matches only IPv4, so IPv6 packets reach the next accept rule.

To reproduce, in the workstation as `user`:

```
ping -6 -c 2 ff02::1%eth0
sudo nft list chain inet filter output
```

Expected: the ping is rejected locally.

Actual: "2 packets transmitted, 0 received" with no local error, and the counter ignores IPv6 packets.

#22 proposes `meta l4proto != tcp`, with ICMPv6 neighbor discovery accepted first so the link keeps working. The only workaround is to disable IPv6 in the workstation (`sysctl -w net.ipv6.conf.all.disable_ipv6=1`). Confirmed on master at 919cbd69; earlier versions untested.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a whonix-workstation-18 clone (Debian 13.5, nftables 1.1.3-1) on Qubes OS 4.3.2 with whonix-firewall 3:19.6-1 built from 919cbd69. IPv6 was on by default in the workstation. I enabled it on the gateway's downstream interface for the capture; its default is unknown. On the Whonix-Gateway's vif for the workstation I captured 3 IPv6 UDP datagrams and 2 ICMPv6 Echo Requests, all to ff02::1, while the IPv4 UDP control to the gateway was rejected locally. The capture shows only arrival at the gateway's interface. Forwarding was untested; no anonymity loss was demonstrated. Procedure, sniffer script and full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md

From logs/before-base.log (one of three UDP lines and one of two ICMPv6 lines shown):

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
