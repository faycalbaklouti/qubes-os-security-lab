In a Whonix-Workstation qube, IPv6 UDP and ICMPv6 Echo Requests sent by `user` leave the qube, while IPv4 UDP is rejected locally with `Operation not permitted`. In `table inet filter`, the workstation firewall uses `ip protocol != tcp` to reject non-TCP output (https://github.com/Whonix/whonix-firewall/blob/919cbd6973baddadbe5de26a5b292d3c031c22db/usr/bin/whonix-workstation-firewall#L396). It matches only IPv4, so IPv6 packets reach the next accept rule.

To reproduce, in the workstation as `user`:

```
ping -6 -c 2 ff02::1%eth0
sudo nft list chain inet filter output
```

Expected: the ping is rejected locally.

Actual: "2 packets transmitted, 0 received" with no local error, and the counter ignores IPv6 packets.

#22 proposes `meta l4proto != tcp`, with ICMPv6 neighbor discovery accepted first so the link keeps working. The only workaround is to disable IPv6 in the workstation (`sysctl -w net.ipv6.conf.all.disable_ipv6=1`). Confirmed on master at 919cbd69; earlier versions untested.

[collapsed: Testing and verification]

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
