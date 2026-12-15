<details><summary>#239 point 1, OpenBSD-like netvm: <code>drop dsthost=evil.example</code>, <code>accept</code>, then <code>accept dsthost=good.example</code>, <code>drop</code>; main, then #244</summary>

```text
### pass F-B-dnsup-main  topology=flip  kernel=e2e-mv2t-main  dns-silent=0  2026-12-13T16:15:57Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 483, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178587.579 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178588.637 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178589.661 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178590.685 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178591.709 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178592.733 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178594.781 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
1797178595.083 eth0 UDP 10.137.0.10:20090 > 193.0.14.129:53 payload=b'^N\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178595.460 eth0 UDP 10.137.0.10:24964 > 202.12.27.33:53 payload=b'\xb2\xbf\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178595.644 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=S
1797178595.645 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=A
1797178595.645 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=AP
1797178595.648 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=A
1797178595.649 eth0 TCP 10.137.0.10:49166 > 198.51.100.7:80 flags=AF
1797178595.652 eth0 UDP 10.137.0.10:62165 > 198.51.100.7:9999 payload=b'B-echo'
1797178595.837 eth0 UDP 10.137.0.10:2570 > 192.58.128.30:53 payload=b' \xa5\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178596.218 eth0 UDP 10.137.0.10:26152 > 202.12.27.33:53 payload=b'\x91\xe3\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178596.967 eth0 UDP 10.137.0.10:38966 > 192.36.148.17:53 payload=b'~\xe9\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178597.344 eth0 UDP 10.137.0.10:50200 > 198.41.0.4:53 payload=b'$\xe4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178597.720 eth0 UDP 10.137.0.10:46512 > 192.5.5.241:53 payload=b'\xdd\xd8\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178598.097 eth0 UDP 10.137.0.10:8570 > 170.247.170.2:53 payload=b'\xbd\xdd\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178598.474 eth0 UDP 10.137.0.10:41695 > 192.36.148.17:53 payload=b"\xe4'\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00"
1797178599.226 eth0 UDP 10.137.0.10:29284 > 193.0.14.129:53 payload=b'\xce}\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178599.980 eth0 UDP 10.137.0.10:56742 > 192.33.4.12:53 payload=b'\xdf\x1c\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178600.357 eth0 UDP 10.137.0.10:22504 > 199.7.83.42:53 payload=b'4\xc4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178600.734 eth0 UDP 10.137.0.10:2529 > 198.97.190.53:53 payload=b'\xe4v\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-gw received
--- firewall console (new lines)
[2026-12-13 16:16:23] 2026-12-13T16:16:23-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:16:23] 2026-12-13T16:16:23-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
[2026-12-13 16:16:27] 2026-12-13T16:16:27-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:27] 2026-12-13T16:16:27-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:35] 2026-12-13T16:16:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:36] 2026-12-13T16:16:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:37] 2026-12-13T16:16:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:38] 2026-12-13T16:16:38-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:39] 2026-12-13T16:16:39-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:39] 2026-12-13T16:16:39-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:40] 2026-12-13T16:16:40-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:41] 2026-12-13T16:16:41-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:16:42] 2026-12-13T16:16:42-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:16:42] 2026-12-13T16:16:42-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve

### pass F-B-dnsup-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:16:42Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 486, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178634.400 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'\x0b\x16\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178641.823 eth0 UDP 10.137.0.10:14816 > 198.97.190.53:53 payload=b'\x99_\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178642.199 eth0 UDP 10.137.0.10:54262 > 198.97.190.53:53 payload=b'x\x93\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178642.461 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=S
1797178642.461 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=A
1797178642.461 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=AP
1797178642.465 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=A
1797178642.465 eth0 TCP 10.137.0.10:37580 > 198.51.100.7:80 flags=AF
1797178642.468 eth0 UDP 10.137.0.10:30132 > 198.51.100.7:9999 payload=b'B-echo'
1797178642.953 eth0 UDP 10.137.0.10:28681 > 192.33.4.12:53 payload=b'\x99K\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178643.329 eth0 UDP 10.137.0.10:8927 > 192.5.5.241:53 payload=b'$\xc7\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178643.706 eth0 UDP 10.137.0.10:55267 > 192.203.230.10:53 payload=b'\xb0N\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178644.083 eth0 UDP 10.137.0.10:45586 > 193.0.14.129:53 payload=b'W)\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178644.460 eth0 UDP 10.137.0.10:30963 > 192.112.36.4:53 payload=b'>U\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178644.836 eth0 UDP 10.137.0.10:32500 > 192.36.148.17:53 payload=b'^a\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178645.213 eth0 UDP 10.137.0.10:53016 > 170.247.170.2:53 payload=b'\xd2G\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178645.590 eth0 UDP 10.137.0.10:60455 > 192.33.4.12:53 payload=b'\xb0\xfd\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178646.343 eth0 UDP 10.137.0.10:46986 > 170.247.170.2:53 payload=b'\xf2Y\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178647.097 eth0 UDP 10.137.0.10:17292 > 192.58.128.30:53 payload=b'\xeae\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178634.401 dns-udp from 10.137.0.10:25781 name=evil.example -> 198.51.100.66
--- firewall console (new lines)
[2026-12-13 16:16:53]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:16:53]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:16:53]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:16:54] 2026-12-13T16:16:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:16:59] 2026-12-13T16:16:59-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:17:00] 2026-12-13T16:17:00-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:17:04] 2026-12-13T16:17:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:17:08] 2026-12-13T16:17:08-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:17:08] 0   evil.example   drop
[2026-12-13 16:17:10] 2026-12-13T16:17:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:17:10] 2026-12-13T16:17:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:17:10] 2026-12-13T16:17:10-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12

### pass F-E-dnsup-main  topology=flip  kernel=e2e-mv2t-main  dns-silent=0  2026-12-13T16:18:15Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 496, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
http:198.51.100.7                        -> curl: (28) Connection timed out after 10002 milliseconds
udp:198.51.100.7:9999:E-echo             -> no reply (TimeoutError)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
--- DNS queries the test resolver in e2e-mv2t-gw received
--- firewall console (new lines)
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:55] 2026-12-13T16:18:55-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:56] 2026-12-13T16:18:56-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:56] 2026-12-13T16:18:56-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:57] 2026-12-13T16:18:57-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:58] 2026-12-13T16:18:58-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:18:59] 2026-12-13T16:18:59-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:00] 2026-12-13T16:19:00-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:01] 2026-12-13T16:19:01-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:02] 2026-12-13T16:19:02-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:02] 2026-12-13T16:19:02-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:19:04] 2026-12-13T16:19:04-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:19:04] 2026-12-13T16:19:04-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve

### pass F-E-dnsup-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:19:12Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 499, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:E-echo             -> reply b'echo:E-echo'
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178781.982 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'&\xb8\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178781.982 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=S
1797178781.983 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=A
1797178781.983 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=AP
1797178781.984 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=A
1797178781.985 eth0 TCP 10.137.0.10:14816 > 198.51.100.7:80 flags=AF
1797178781.987 eth0 UDP 10.137.0.10:54262 > 198.51.100.7:9999 payload=b'E-echo'
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178781.982 dns-udp from 10.137.0.10:25781 name=good.example -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:19:21]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:19:21]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:19:21]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:19:22] 2026-12-13T16:19:22-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:19:26] 2026-12-13T16:19:26-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:19:28] 2026-12-13T16:19:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:19:28] 2026-12-13T16:19:28-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:19:31] 2026-12-13T16:19:31-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:19:31] 2026-12-13T16:19:31-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0001" = "action=drop"
[2026-12-13 16:19:36] 2026-12-13T16:19:36-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:19:36] 1   any   drop
[2026-12-13 16:19:38] 2026-12-13T16:19:38-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:19:38] 2026-12-13T16:19:38-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0001" = "action=drop"
[2026-12-13 16:19:38] 2026-12-13T16:19:38-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
```

</details>

<details><summary>#239 point 2, DNS not answering: <code>drop dsthost=evil.example</code>, <code>accept</code>; main, then #244 (normal netvm, then OpenBSD-like)</summary>

```text
### pass B-dnsdown-main  topology=normal  kernel=e2e-mv2t-main  dns-silent=1  2026-12-13T16:05:16Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 442, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
tcp:198.51.100.66:80                     -> no connection (OSError)
http:198.51.100.7                        -> curl: (28) Operation timed out after 10002 milliseconds with 0 bytes received
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177936.677 vif442.0 UDP 10.137.0.7:13035 > 10.139.1.1:53 payload=b'\x0cQ\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177941.678 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.678 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.679 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.679 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.679 vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
1797177941.713 vif442.0 UDP 10.137.0.7:19942 > 10.139.1.1:53 payload=b'\xa3\x17\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177946.714 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177946.715 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177946.715 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177946.715 vif442.0 UDP 10.137.0.7:39397 > 10.139.1.1:53 payload=b'\xf9\xff\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177951.715 vif442.0 UDP 10.137.0.7:25193 > 192.33.4.12:53 payload=b'\x9c\xe4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177951.715 vif442.0 UDP 10.137.0.7:33182 > 10.139.1.1:53 payload=b'\x15\xf4\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177956.716 vif442.0 UDP 10.137.0.7:18659 > 199.7.83.42:53 payload=b'\xcc\xd8\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177956.716 vif442.0 TCP 10.137.0.7:58056 > 198.51.100.7:80 flags=S
1797177956.716 vif442.0 UDP 10.137.0.7:25700 > 10.139.1.1:53 payload=b'i\x8d\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177936.678 dns-udp from 10.137.0.7:13035 name=evil.example -> ignored (dns-silent)
1797177941.714 dns-udp from 10.137.0.7:19942 name=evil.example -> ignored (dns-silent)
1797177946.715 dns-udp from 10.137.0.7:39397 name=evil.example -> ignored (dns-silent)
1797177951.715 dns-udp from 10.137.0.7:33182 name=evil.example -> ignored (dns-silent)
1797177956.716 dns-udp from 10.137.0.7:25700 name=evil.example -> ignored (dns-silent)
--- firewall console (new lines)
[2026-12-13 16:05:25]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:05:25]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:05:25]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:05:25]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:05:25]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:05:25]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:05:26] 2026-12-13T16:05:26-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:05:26] 2026-12-13T16:05:26-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:05:31] 2026-12-13T16:05:31-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:05:31] 0   evil.example   drop
[2026-12-13 16:05:32] 2026-12-13T16:05:32-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:05:32] 2026-12-13T16:05:32-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:05:32] 2026-12-13T16:05:32-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
2026-12-13T16:05:41-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:05:46] 2026-12-13T16:05:46-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:05:51] 2026-12-13T16:05:51-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
2026-12-13T16:05:56-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve

### pass B-dnsdown-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=1  2026-12-13T16:06:00Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 446, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> curl: (28) Connection timed out after 10002 milliseconds
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177980.665 vif446.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x95\x91\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177985.666 vif446.0 UDP 10.137.0.7:14816 > 10.139.1.1:53 payload=b'\x9a\xa4\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177990.666 vif446.0 UDP 10.137.0.7:54262 > 10.139.1.1:53 payload=b'5n\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177995.666 vif446.0 UDP 10.137.0.7:37580 > 10.139.1.1:53 payload=b'71\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178000.667 vif446.0 UDP 10.137.0.7:30132 > 10.139.1.1:53 payload=b'\xf0\x7f\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178005.667 vif446.0 UDP 10.137.0.7:28681 > 10.139.1.1:53 payload=b'\x92\xd1\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177980.666 dns-udp from 10.137.0.7:25781 name=evil.example -> ignored (dns-silent)
1797177985.666 dns-udp from 10.137.0.7:14816 name=evil.example -> ignored (dns-silent)
1797177990.666 dns-udp from 10.137.0.7:54262 name=evil.example -> ignored (dns-silent)
1797177995.667 dns-udp from 10.137.0.7:37580 name=evil.example -> ignored (dns-silent)
1797178000.667 dns-udp from 10.137.0.7:30132 name=evil.example -> ignored (dns-silent)
1797178005.668 dns-udp from 10.137.0.7:28681 name=evil.example -> ignored (dns-silent)
--- firewall console (new lines)
[2026-12-13 16:06:10]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:06:10]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:06:10]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:06:10]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:06:10]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:06:10]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:06:10] 2026-12-13T16:06:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:06:10] 2026-12-13T16:06:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:06:15] 2026-12-13T16:06:15-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:06:15] 0   evil.example   drop
[2026-12-13 16:06:16] 2026-12-13T16:06:16-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:06:16] 2026-12-13T16:06:16-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:06:16] 2026-12-13T16:06:16-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
2026-12-13T16:06:25-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:30] 2026-12-13T16:06:30-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:35] 2026-12-13T16:06:35-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:40] 2026-12-13T16:06:40-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:06:45] 2026-12-13T16:06:45-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet

### pass F-B-dnsdown-main  topology=flip  kernel=e2e-mv2t-main  dns-silent=1  2026-12-13T16:20:53Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 505, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178883.617 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178884.677 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178885.701 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178886.725 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178887.749 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178888.773 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178890.821 eth0 TCP 10.137.0.10:9752 > 198.51.100.66:80 flags=S
1797178891.108 eth0 UDP 10.137.0.10:57190 > 192.203.230.10:53 payload=b'\xf5\xae\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178891.485 eth0 UDP 10.137.0.10:5254 > 170.247.170.2:53 payload=b'|\x0c\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178891.675 eth0 TCP 10.137.0.10:61155 > 198.51.100.7:80 flags=S
1797178891.675 eth0 TCP 10.137.0.10:61155 > 198.51.100.7:80 flags=A
1797178891.675 eth0 TCP 10.137.0.10:61155 > 198.51.100.7:80 flags=AP
1797178891.679 eth0 TCP 10.137.0.10:61155 > 198.51.100.7:80 flags=A
1797178891.679 eth0 TCP 10.137.0.10:61155 > 198.51.100.7:80 flags=AF
1797178891.682 eth0 UDP 10.137.0.10:64728 > 198.51.100.7:9999 payload=b'B-echo'
1797178891.862 eth0 UDP 10.137.0.10:8536 > 199.7.83.42:53 payload=b'j*\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178892.239 eth0 UDP 10.137.0.10:51955 > 192.36.148.17:53 payload=b'\x96\xef\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178892.615 eth0 UDP 10.137.0.10:7379 > 198.97.190.53:53 payload=b'\x8a\xeb\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178892.992 eth0 UDP 10.137.0.10:17779 > 192.36.148.17:53 payload=b':\xb4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178893.745 eth0 UDP 10.137.0.10:3264 > 198.97.190.53:53 payload=b'\xf3\x81\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178894.498 eth0 UDP 10.137.0.10:44101 > 170.247.170.2:53 payload=b'\xb0(\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178895.253 eth0 UDP 10.137.0.10:59728 > 192.33.4.12:53 payload=b'\x1e\x9b\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178895.628 eth0 UDP 10.137.0.10:34171 > 192.58.128.30:53 payload=b'\xcf)\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178896.005 eth0 UDP 10.137.0.10:23869 > 193.0.14.129:53 payload=b'\x0e\xe2\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178896.382 eth0 UDP 10.137.0.10:50473 > 192.5.5.241:53 payload=b'\x03\x9a\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797178896.759 eth0 UDP 10.137.0.10:60017 > 199.7.91.13:53 payload=b'\xee\xab\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-gw received
--- firewall console (new lines)
[2026-12-13 16:21:19] 2026-12-13T16:21:19-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:21:19] 2026-12-13T16:21:19-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
[2026-12-13 16:21:23] 2026-12-13T16:21:23-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:23] 2026-12-13T16:21:23-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
2026-12-13T16:21:31-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:31] 2026-12-13T16:21:31-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:32] 2026-12-13T16:21:32-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:32] 2026-12-13T16:21:32-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:32] 2026-12-13T16:21:32-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:32] 2026-12-13T16:21:32-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:32] 2026-12-13T16:21:32-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:32] 2026-12-13T16:21:32-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:33] 2026-12-13T16:21:33-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:33] 2026-12-13T16:21:33-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:33] 2026-12-13T16:21:33-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:33] 2026-12-13T16:21:33-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:34] 2026-12-13T16:21:34-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:34] 2026-12-13T16:21:34-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:35] 2026-12-13T16:21:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:35] 2026-12-13T16:21:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:35] 2026-12-13T16:21:35-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:35] 2026-12-13T16:21:35-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:36] 2026-12-13T16:21:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:36] 2026-12-13T16:21:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:36] 2026-12-13T16:21:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:36] 2026-12-13T16:21:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:36] 2026-12-13T16:21:36-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:36] 2026-12-13T16:21:36-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:37] 2026-12-13T16:21:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:37] 2026-12-13T16:21:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:37] 2026-12-13T16:21:37-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:37] 2026-12-13T16:21:37-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-13 16:21:38] 2026-12-13T16:21:38-00:00: [ERROR] [dispatcher] No uplink interface
[2026-12-13 16:21:38] 2026-12-13T16:21:38-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve

### pass F-B-dnsdown-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=1  2026-12-13T16:21:38Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 508, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> curl: (28) Connection timed out after 10002 milliseconds
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178928.310 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'ni\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178933.311 eth0 UDP 10.137.0.10:14816 > 10.139.1.1:53 payload=b'3\x16\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178938.311 eth0 UDP 10.137.0.10:54262 > 10.139.1.1:53 payload=b'\x9c\xcf\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178943.312 eth0 UDP 10.137.0.10:37580 > 10.139.1.1:53 payload=b'\xeb(\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178948.312 eth0 UDP 10.137.0.10:30132 > 10.139.1.1:53 payload=b'\x04\x0f\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797178953.313 eth0 UDP 10.137.0.10:28681 > 10.139.1.1:53 payload=b'`\x04\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178928.311 dns-udp from 10.137.0.10:25781 name=evil.example -> ignored (dns-silent)
1797178933.312 dns-udp from 10.137.0.10:14816 name=evil.example -> ignored (dns-silent)
1797178938.312 dns-udp from 10.137.0.10:54262 name=evil.example -> ignored (dns-silent)
1797178943.312 dns-udp from 10.137.0.10:37580 name=evil.example -> ignored (dns-silent)
1797178948.313 dns-udp from 10.137.0.10:30132 name=evil.example -> ignored (dns-silent)
1797178953.313 dns-udp from 10.137.0.10:28681 name=evil.example -> ignored (dns-silent)
--- firewall console (new lines)
[2026-12-13 16:21:47]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:21:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:21:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:21:48] 2026-12-13T16:21:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:21:53] 2026-12-13T16:21:53-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:21:54] 2026-12-13T16:21:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:21:54] 2026-12-13T16:21:54-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:21:58] 2026-12-13T16:21:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:21:58] 2026-12-13T16:21:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:22:02] 2026-12-13T16:22:02-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:22:02] 0   evil.example   drop
[2026-12-13 16:22:04] 2026-12-13T16:22:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:22:04] 2026-12-13T16:22:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:22:04] 2026-12-13T16:22:04-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
2026-12-13T16:22:13-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:22:18] 2026-12-13T16:22:18-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:22:23] 2026-12-13T16:22:23-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:22:28] 2026-12-13T16:22:28-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
[2026-12-13 16:22:33] 2026-12-13T16:22:33-00:00: [WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
```

</details>

<details><summary>Regression on #244: default rules and live rule change (both topologies), dsthost rules with DNS up, unresolved accept rule, NXDOMAIN/NODATA</summary>

```text
### pass C-normal-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:13:39Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 470, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
ping:198.51.100.7                        -> reply
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797178438.777 vif470.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x1c\r\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797178438.779 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797178438.779 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=R
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797178438.782 vif470.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
1797178438.798 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797178438.798 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797178438.798 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797178438.799 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797178438.799 vif470.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797178438.801 vif470.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797178438.801 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=S
1797178438.802 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797178438.802 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=AF
1797178438.802 vif470.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797178438.805 vif470.0 ICMP 10.137.0.7 > 198.51.100.7
--- DNS queries the test resolver in e2e-mv2t-net received
1797178438.778 dns-udp from 10.137.0.7:25781 name=example.com -> 198.51.100.7
1797178438.782 dns-tcp from 10.137.0.7:14816 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:13:47]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:13:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:13:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:13:47]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:13:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:13:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:13:48] 2026-12-13T16:13:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:13:53] 2026-12-13T16:13:53-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:54] 2026-12-13T16:13:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:13:54] 2026-12-13T16:13:54-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### reload C-normal-pr244  topology=normal  firewall e2e-mv2t-fw kernel e2e-mv2t-pr244  2026-12-13T16:14:06Z
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-net:
  vif470.0 UDP 10.137.0.7:27318 > 198.97.190.53:53 payload=b'R\x05\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:3784 > 192.33.4.12:53 payload=b'\xc9\x00\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:32623 > 202.12.27.33:53 payload=b'|d\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01
  vif470.0 UDP 10.137.0.7:19899 > 192.203.230.10:53 payload=b'\xf1\xdc\x00\x10\x00\x01\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:38846 > 170.247.170.2:53 payload=b'\xccI\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 UDP 10.137.0.7:41380 > 193.0.14.129:53 payload=b'\xbf\xf2\x00\x10\x00\x01\x00\x00\x00\x00\x
  vif470.0 UDP 10.137.0.7:22601 > 198.97.190.53:53 payload=b'#\xdc\x00\x10\x00\x01\x00\x00\x00\x00\x00
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=S
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=AP
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:60560 > 198.51.100.7:80 flags=AF
  vif470.0 UDP 10.137.0.7:9375 > 10.139.1.1:53 payload=b'T`\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x0
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-net:
  vif470.0 UDP 10.137.0.7:27314 > 198.51.100.7:9999 payload=b'R-echo'
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=S
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=AP
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=A
  vif470.0 TCP 10.137.0.7:4308 > 198.51.100.7:80 flags=AF
  vif470.0 UDP 10.137.0.7:39580 > 10.139.1.1:53 payload=b'\xd1t\x01\x00\x00\x01\x00\x00\x00\x00\x00\x0
--- firewall console lines about rule changes
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:06] 
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
--
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:06] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
--
[2026-12-13 16:14:06] 2026-12-13T16:14:06-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:06] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:14:06] 1   any   accept
[2026-12-13 16:14:18] 2026-12-13T16:14:18-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
--
[2026-12-13 16:14:18] 2026-12-13T16:14:18-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:14:18] 0   any   accept

### pass F-C-normal-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:14:57Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 478, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
ping:198.51.100.7                        -> reply
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797178527.793 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'\x8e\xb0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797178527.795 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=S
1797178527.795 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=A
1797178527.795 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=AP
1797178527.796 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=A
1797178527.796 eth0 TCP 10.137.0.10:14816 > 10.139.1.1:53 flags=AF
1797178527.810 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=S
1797178527.810 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=A
1797178527.811 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=AP
1797178527.812 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=A
1797178527.813 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=AF
1797178527.814 eth0 UDP 10.137.0.10:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797178527.814 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=S
1797178527.815 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=A
1797178527.815 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=AF
1797178527.815 eth0 TCP 10.137.0.10:30132 > 198.51.100.7:80 flags=A
1797178527.817 eth0 ICMP 10.137.0.10 > 198.51.100.7
--- DNS queries the test resolver in e2e-mv2t-gw received
1797178527.794 dns-udp from 10.137.0.10:25781 name=example.com -> 198.51.100.7
1797178527.796 dns-tcp from 10.137.0.10:14816 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:15:06]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:15:06]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:15:06]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:15:07] 2026-12-13T16:15:07-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:15:12] 2026-12-13T16:15:12-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:15:13] 2026-12-13T16:15:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:15:13] 2026-12-13T16:15:13-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:15:17] 2026-12-13T16:15:17-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:15:21] 2026-12-13T16:15:21-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:23] 2026-12-13T16:15:23-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:15:23] 2026-12-13T16:15:23-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12

### reload F-C-normal-pr244  topology=flip  firewall e2e-mv2t-fw2 kernel e2e-mv2t-pr244  2026-12-13T16:15:34Z
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-gw:
  eth0 UDP 10.137.0.10:46986 > 192.203.230.10:53 payload=b'\xb79\x00\x10\x00\x01\x00\x00\x00\x00\x00\x
  eth0 UDP 10.137.0.10:17292 > 192.58.128.30:53 payload=b';6\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x
  eth0 UDP 10.137.0.10:27318 > 192.203.230.10:53 payload=b'\xb0*\x00\x10\x00\x01\x00\x00\x00\x00\x00\x
  eth0 UDP 10.137.0.10:3784 > 192.33.4.12:53 payload=b'\xec\x9c\x00\x10\x00\x01\x00\x00\x00\x00\x00\x0
  eth0 UDP 10.137.0.10:32623 > 170.247.170.2:53 payload=b'\xac>\x00\x10\x00\x01\x00\x00\x00\x00\x00\x0
  eth0 UDP 10.137.0.10:19899 > 192.5.5.241:53 payload=b'\xf9V\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\
  eth0 UDP 10.137.0.10:38846 > 199.7.91.13:53 payload=b'p\x87\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\
  eth0 UDP 10.137.0.10:41380 > 192.58.128.30:53 payload=b'\xbe~\x00\x10\x00\x01\x00\x00\x00\x00\x00\x0
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=S
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=AP
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:22601 > 198.51.100.7:80 flags=AF
  eth0 UDP 10.137.0.10:60560 > 10.139.1.1:53 payload=b'\n\xb6\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\
  eth0 UDP 10.137.0.10:9375 > 192.112.36.4:53 payload=b'\xd4\x07\x00\x10\x00\x01\x00\x00\x00\x00\x00\x
  eth0 UDP 10.137.0.10:27314 > 192.5.5.241:53 payload=b'J9\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-gw:
  eth0 UDP 10.137.0.10:4308 > 198.51.100.7:9999 payload=b'R-echo'
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=S
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=AP
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=A
  eth0 TCP 10.137.0.10:39580 > 198.51.100.7:80 flags=AF
  eth0 UDP 10.137.0.10:11448 > 10.139.1.1:53 payload=b'\xe7\xc1\x01\x00\x00\x01\x00\x00\x00\x00\x00\x0
--- firewall console lines about rule changes
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:35] 
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
--
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:35] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
--
[2026-12-13 16:15:35] 2026-12-13T16:15:35-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:35] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:15:35] 1   any   accept
[2026-12-13 16:15:47] 2026-12-13T16:15:47-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.12/"
--
[2026-12-13 16:15:47] 2026-12-13T16:15:47-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:15:47] 0   any   accept

### pass B-dnsup-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:04:40Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 440, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177900.964 vif440.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x14\xe8\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177908.368 vif440.0 UDP 10.137.0.7:14816 > 192.112.36.4:53 payload=b'\x8a\x18\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177908.744 vif440.0 UDP 10.137.0.7:54262 > 192.5.5.241:53 payload=b'\x18\xc3\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177909.015 vif440.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=S
1797177909.015 vif440.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=A
1797177909.015 vif440.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=AP
1797177909.016 vif440.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=A
1797177909.017 vif440.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=AF
1797177909.020 vif440.0 UDP 10.137.0.7:30132 > 198.51.100.7:9999 payload=b'B-echo'
1797177909.121 vif440.0 UDP 10.137.0.7:28681 > 192.36.148.17:53 payload=b'\xad^\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177909.498 vif440.0 UDP 10.137.0.7:8927 > 192.58.128.30:53 payload=b'\x9e0\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177909.874 vif440.0 UDP 10.137.0.7:55267 > 192.112.36.4:53 payload=b'\xda\x15\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177910.627 vif440.0 UDP 10.137.0.7:45586 > 192.5.5.241:53 payload=b'\x1d\xcc\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177911.381 vif440.0 UDP 10.137.0.7:30963 > 192.203.230.10:53 payload=b'\xe5!\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177911.758 vif440.0 UDP 10.137.0.7:32500 > 192.33.4.12:53 payload=b'K\xea\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177912.134 vif440.0 UDP 10.137.0.7:53016 > 192.33.4.12:53 payload=b'\xa4\x17\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177912.888 vif440.0 UDP 10.137.0.7:60455 > 170.247.170.2:53 payload=b'F\x10\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177913.264 vif440.0 UDP 10.137.0.7:46986 > 170.247.170.2:53 payload=b'\xe7f\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177914.017 vif440.0 UDP 10.137.0.7:17292 > 192.36.148.17:53 payload=b'n\x80\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177900.964 dns-udp from 10.137.0.7:25781 name=evil.example -> 198.51.100.66
--- firewall console (new lines)
[2026-12-13 16:04:50]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:04:50]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:04:50]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:04:50]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:04:50]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:04:50]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:04:50] 2026-12-13T16:04:50-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:04:50] 2026-12-13T16:04:50-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:04:55] 2026-12-13T16:04:55-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:04:55] 0   evil.example   drop
[2026-12-13 16:04:57] 2026-12-13T16:04:57-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:04:57] 2026-12-13T16:04:57-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:04:57] 2026-12-13T16:04:57-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass E-dnsup-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:08:42Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall domain: domid 456, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:E-echo             -> reply b'echo:E-echo'
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797178142.805 vif456.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b't\x16\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178142.806 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=S
1797178142.806 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=R
1797178142.809 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=S
1797178142.809 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=A
1797178142.809 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=AP
1797178142.810 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=A
1797178142.810 vif456.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=AF
1797178142.812 vif456.0 UDP 10.137.0.7:54262 > 198.51.100.7:9999 payload=b'E-echo'
--- DNS queries the test resolver in e2e-mv2t-net received
1797178142.806 dns-udp from 10.137.0.7:25781 name=good.example -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:08:51]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:08:51]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:08:51]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:08:51]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:08:51]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:08:51]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:08:52] 2026-12-13T16:08:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:08:52] 2026-12-13T16:08:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:08:57] 2026-12-13T16:08:57-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:08:57] 1   any   drop
[2026-12-13 16:08:58] 2026-12-13T16:08:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:08:58] 2026-12-13T16:08:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:08:58] 2026-12-13T16:08:58-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass E-dnsdown-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=1  2026-12-13T16:10:05Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall domain: domid 460, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
http:198.51.100.7                        -> curl: (28) Connection timed out after 10002 milliseconds
udp:198.51.100.7:9999:E-echo             -> no reply (TimeoutError)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797178225.487 vif460.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\xe8\xcc\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178230.488 vif460.0 UDP 10.137.0.7:14816 > 10.139.1.1:53 payload=b'-K\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178235.488 vif460.0 UDP 10.137.0.7:54262 > 10.139.1.1:53 payload=b'\x07{\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178240.489 vif460.0 UDP 10.137.0.7:37580 > 10.139.1.1:53 payload=b'\xf1\xb3\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178245.489 vif460.0 UDP 10.137.0.7:30132 > 10.139.1.1:53 payload=b'gW\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178250.490 vif460.0 UDP 10.137.0.7:28681 > 10.139.1.1:53 payload=b'\xb1w\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-net received
1797178225.488 dns-udp from 10.137.0.7:25781 name=good.example -> ignored (dns-silent)
1797178230.488 dns-udp from 10.137.0.7:14816 name=good.example -> ignored (dns-silent)
1797178235.489 dns-udp from 10.137.0.7:54262 name=good.example -> ignored (dns-silent)
1797178240.489 dns-udp from 10.137.0.7:37580 name=good.example -> ignored (dns-silent)
1797178245.490 dns-udp from 10.137.0.7:30132 name=good.example -> ignored (dns-silent)
1797178250.492 dns-udp from 10.137.0.7:28681 name=good.example -> ignored (dns-silent)
--- firewall console (new lines)
[2026-12-13 16:10:14]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:10:14]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:10:14]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:10:14]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:10:14]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:10:14]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:10:15] 2026-12-13T16:10:15-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:10:15] 2026-12-13T16:10:15-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:10:19] 2026-12-13T16:10:19-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:10:19] 1   any   drop
[2026-12-13 16:10:21] 2026-12-13T16:10:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:10:21] 2026-12-13T16:10:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:10:21] 2026-12-13T16:10:21-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
2026-12-13T16:10:30-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:10:35] 2026-12-13T16:10:35-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:10:40] 2026-12-13T16:10:40-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:10:45] 2026-12-13T16:10:45-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve
[2026-12-13 16:10:50] 2026-12-13T16:10:50-00:00: [WARNING] [rules] Ignoring rule 0   good.example   accept, could not resolve

### pass N-nxnodata-pr244  topology=normal  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:30:38Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST            PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    nx.example      -         -        -               -          -       -
1   drop    nodata.example  -         -        -               -          -       -
2   accept  -               -         -        -               -          -       -
--- firewall domain: domid 537, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:N-echo             -> reply b'echo:N-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797179458.718 vif537.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x13f\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x02nx\x07example\x00\x00\x01\x00\x01'
1797179458.719 vif537.0 UDP 10.137.0.7:14816 > 10.139.1.1:53 payload=b'w\xaa\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x06nodata\x07example\x00\x00\x01\x00\x01'
1797179458.719 vif537.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797179458.719 vif537.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797179458.719 vif537.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797179458.720 vif537.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797179458.721 vif537.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797179458.722 vif537.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'N-echo'
--- DNS queries the test resolver in e2e-mv2t-net received
1797179458.718 dns-udp from 10.137.0.7:25781 name=nx.example -> NXDOMAIN (with SOA)
1797179458.719 dns-udp from 10.137.0.7:14816 name=nodata.example -> NODATA (with SOA)
--- firewall console (new lines)
[2026-12-13 16:30:47]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:30:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:30:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:30:47]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:30:47]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:30:47]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:30:48] 2026-12-13T16:30:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:30:48] 2026-12-13T16:30:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=nx.example"
[2026-12-13 16:30:48] 2026-12-13T16:30:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop dsthost=nodata.example"
[2026-12-13 16:30:53] 2026-12-13T16:30:53-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:30:53] 0   nx.example   drop
[2026-12-13 16:30:53] 1   nodata.example   drop
[2026-12-13 16:30:54] 2026-12-13T16:30:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:30:54] 2026-12-13T16:30:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=nx.example"
[2026-12-13 16:30:54] 2026-12-13T16:30:54-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop dsthost=nodata.example"
[2026-12-13 16:30:54] 2026-12-13T16:30:54-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass F-N-nxnodata-pr244  topology=flip  kernel=e2e-mv2t-pr244  dns-silent=0  2026-12-13T16:33:15Z
--- client firewall (qvm-firewall e2e-mv2t-cli2 list)
NO  ACTION  HOST            PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    nx.example      -         -        -               -          -       -
1   drop    nodata.example  -         -        -               -          -       -
2   accept  -               -         -        -               -          -       -
--- firewall kernelopts: --ipv4=10.137.0.10 --ipv4-gw=10.137.0.11  netvm: ''
--- OpenBSD-like gateway e2e-mv2t-gw (10.137.0.11), netvm e2e-mv2t-fw2: services
responder up
--- firewall domain: domid 548, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz",
25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110  /var/lib/qubes/vm-kernels/e2e-mv2t-pr244/vmlinuz
--- probes from e2e-mv2t-cli2 (10.137.0.12)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:N-echo             -> reply b'echo:N-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.10) seen in e2e-mv2t-gw
1797179625.228 eth0 UDP 10.137.0.10:25781 > 10.139.1.1:53 payload=b'\x19\x98\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x02nx\x07example\x00\x00\x01\x00\x01'
1797179625.229 eth0 UDP 10.137.0.10:14816 > 10.139.1.1:53 payload=b'\x8f\xa1\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x06nodata\x07example\x00\x00\x01\x00\x01'
1797179625.230 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=S
1797179625.230 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=A
1797179625.230 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=AP
1797179625.231 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=A
1797179625.232 eth0 TCP 10.137.0.10:54262 > 198.51.100.7:80 flags=AF
1797179625.233 eth0 UDP 10.137.0.10:37580 > 198.51.100.7:9999 payload=b'N-echo'
--- DNS queries the test resolver in e2e-mv2t-gw received
1797179625.229 dns-udp from 10.137.0.10:25781 name=nx.example -> NXDOMAIN (with SOA)
1797179625.229 dns-udp from 10.137.0.10:14816 name=nodata.example -> NODATA (with SOA)
--- firewall console (new lines)
[2026-12-13 16:33:24]                                           NetVM IP on uplink network: 10.137.0.11
[2026-12-13 16:33:24]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:33:24]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:33:25] 2026-12-13T16:33:25-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:33:29] 2026-12-13T16:33:29-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-13 16:33:31] 2026-12-13T16:33:31-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
[2026-12-13 16:33:31] 2026-12-13T16:33:31-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.11
[2026-12-13 16:33:34] 2026-12-13T16:33:34-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:33:34] 2026-12-13T16:33:34-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=nx.example"
[2026-12-13 16:33:34] 2026-12-13T16:33:34-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0001" = "action=drop dsthost=nodata.example"
[2026-12-13 16:33:39] 2026-12-13T16:33:39-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.12
[2026-12-13 16:33:39] 0   nx.example   drop
[2026-12-13 16:33:39] 1   nodata.example   drop
[2026-12-13 16:33:41] 2026-12-13T16:33:41-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/policy" = "drop"
[2026-12-13 16:33:41] 2026-12-13T16:33:41-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0000" = "action=drop dsthost=nx.example"
[2026-12-13 16:33:41] 2026-12-13T16:33:41-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.12/0001" = "action=drop dsthost=nodata.example"
[2026-12-13 16:33:41] 2026-12-13T16:33:41-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.12
```

</details>
