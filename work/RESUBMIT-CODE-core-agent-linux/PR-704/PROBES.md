# conntrack probes for PR-704 (throwaway network namespaces on the lane host)

Host <lab-host>, kernel 7.0.0-1021-aws, conntrack v1.4.8 (conntrack-tools), 2026-12-15 13:45-14:15 UTC. Scripts: ct-probe.sh, ct-probe6.sh, ct-probe-type.sh (same folder). Each creates two namespaces joined by a veth pair, registers conntrack with an nft output rule, sends traffic from the first, and deletes the namespaces at the end.

## Portless flows and protocol names (ct-probe.sh)

```
unknown  50 599 src=10.250.70.1 dst=10.250.70.2 [UNREPLIED] src=10.250.70.2 dst=10.250.70.1 mark=0 use=1
icmp     1 29 src=10.250.70.1 dst=10.250.70.2 type=8 code=0 id=25825 src=10.250.70.2 dst=10.250.70.1 type=0 code=0 id=25825 mark=0 use=1
gre      47 29 src=10.250.70.1 dst=10.250.70.2 srckey=0x0 dstkey=0x0 [UNREPLIED] src=10.250.70.2 dst=10.250.70.1 srckey=0x0 dstkey=0x0 mark=0 use=1
$ conntrack -D --src 10.250.70.1 --dst 10.250.70.2 --proto unknown
conntrack v1.4.8 (conntrack-tools): `unknown' unsupported protocol
rc=2
$ conntrack -D --src 10.250.70.1 --dst 10.250.70.2 --proto 50
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been deleted.
$ conntrack -D --src 10.250.70.1 --dst 10.250.70.2 --proto icmp
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been deleted.
$ conntrack -D --src 10.250.70.1 --dst 10.250.70.2 --proto gre
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been deleted.
```

## ICMPv6 line (ct-probe6.sh)

```
icmpv6   58 29 src=fd70:4::1 dst=fd70:4::2 type=128 code=0 id=63996 src=fd70:4::2 dst=fd70:4::1 type=129 code=0 id=63996 mark=0 use=1
$ conntrack -D --src fd70:4::1 --dst fd70:4::2 --proto icmpv6
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been deleted.
```

## Deleting by ICMP type (ct-probe-type.sh)

```
== before
icmp     1 29 src=10.250.71.1 dst=10.250.71.2 type=13 code=0 id=16962 src=10.250.71.2 dst=10.250.71.1 type=14 code=0 id=16962 mark=0 use=1
icmp     1 29 src=10.250.71.1 dst=10.250.71.2 type=8 code=0 id=54475 src=10.250.71.2 dst=10.250.71.1 type=0 code=0 id=54475 mark=0 use=1
icmpv6   58 29 src=fd70:5::1 dst=fd70:5::2 type=128 code=0 id=54477 src=fd70:5::2 dst=fd70:5::1 type=129 code=0 id=54477 mark=0 use=1
== -D --icmp-type 13 (ipv4)
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been deleted.
== -D --icmpv6-type 130 (no such flow)
conntrack v1.4.8 (conntrack-tools): 0 flow entries have been deleted.
rc=1
== left
icmp     1 29 src=10.250.71.1 dst=10.250.71.2 type=8 code=0 id=54475 ...
icmpv6   58 29 src=fd70:5::1 dst=fd70:5::2 type=128 code=0 id=54477 ...
== -D --icmpv6-type 128
conntrack v1.4.8 (conntrack-tools): 1 flow entries have been deleted.
== left
icmp     1 29 src=10.250.71.1 dst=10.250.71.2 type=8 code=0 id=54475 ...
```
