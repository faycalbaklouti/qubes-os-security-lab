Yes, #243 fixes point 1 of #238 in my test. With `accept proto=udp specialtarget=dns` (or `proto=tcp`) followed by `drop`, only DNS to the Qubes DNS addresses on port 53 leaves the firewall now. Current main still forwards UDP (or TCP) to any address and port.

I ran current main (`80bdb884`) and this branch (`9a2b99ed`) on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with a Fedora 44 client, the firewall, and a netvm without uplink that serves DNS on 10.139.1.1, a UDP echo and HTTP on 198.51.100.7, and records every frame the firewall sends it.

| Client rules | Probe | main | #243 |
|---|---|---|---|
| `accept proto=udp specialtarget=dns`, `drop` | DNS over UDP to 10.139.1.1 | answered | answered |
| same | UDP to 198.51.100.7:9999, 198.51.100.7:53, 10.139.1.1:9999 | **forwarded** | dropped |
| `accept proto=tcp specialtarget=dns`, `drop` | DNS over TCP to 10.139.1.1 | answered | answered |
| same | TCP to 198.51.100.7:80, 198.51.100.7:53, 10.139.1.1:9999 | **forwarded** | dropped |

What the netvm received from the firewall with the UDP rules (long lines cut):

```text
# main: the three non-DNS probes leave the firewall
1797177458.303 vif411.0 UDP 10.137.0.7:21252 > 198.51.100.7:9999 payload=b'A-ext-9999'
1797177458.304 vif411.0 UDP 10.137.0.7:12203 > 198.51.100.7:53 payload=b'A-ext-53'
1797177460.307 vif411.0 UDP 10.137.0.7:8906 > 10.139.1.1:9999 payload=b'A-dns-9999'
# #243: only the two DNS queries leave
1797177488.571 vif413.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b';\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com
1797177488.572 vif413.0 UDP 10.137.0.7:14816 > 10.139.1.2:53 payload=b'+\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com
```

On main the client's own queries to the root DNS servers went out too; with #243 they are dropped. Everything else gave the same results on both builds: default rules (DNS over UDP and TCP, HTTP, UDP echo, TCP connect, ping), a rule change with `qvm-firewall` while the firewall runs, `accept specialtarget=dns` without `proto=`, `accept proto=udp dstports=9999` with `accept proto=icmp`, and `dsthost=` drop and accept rules. PLACEHOLDER-COMBINED

The image I built from the head with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR (`f6105eb7...`). Since #241 was merged, the branch conflicts with main only in that file. I'll close #242 in favour of this PR.

PLACEHOLDER-TRACES

Full record with commands, versions, raw logs and packet captures: PLACEHOLDER-PROOF

Written with AI assistance.
