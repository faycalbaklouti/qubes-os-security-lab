# MV2-T-mirage-firewall-243-comment: done (judge JQ-MV2-T, 2026-12-13T16:55:26Z)

Posted on mirage/qubes-mirage-firewall#243: https://github.com/mirage/qubes-mirage-firewall/pull/243#issuecomment-7676363623 (comment id 7676363623, created 2026-12-13T16:55:26Z).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/243.md

## Gates
1. Live re-read 16:49Z and again right before posting: open, not merged, head 9a2b99ed (the tested head), 0 comments, 0 reviews; palainp's body asks whether #243 resolves #238 in our case.
2. Answer first ("Yes, #243 fixes point 1 of #238 in my test"); main/#243 table and 5 verbatim capture lines visible (each found verbatim in the folds); 3 folds (UDP rules, TCP rules, regression); proof permalink 243.md answers 200 logged out; last line "Written with AI assistance.". Point 2 of #238 is his separate PR and is not argued.
4. 0 comments before posting; read back once, identical.

## What I changed and why
Split one 48-word setup sentence in two; put the root-DNS observation (backed by A-238udp-main flows: 13 root-server addresses on main, none on #243) in its own paragraph, apart from the regression list. Everything else as MV2-T wrote it. Judgement: /srv/qubes-lab/runs/completion-20261212/JQ-MV2-T/judgements/mirage__qubes-mirage-firewall__243.md

## Posted text (sha256 8bfd8ea2e055e2c301ae4c8eb9e12b5b30b2ed138186a6734902705be0e6e6c5, 42127 characters)

~~~~markdown
Yes, #243 fixes point 1 of #238 in my test. With `accept proto=udp specialtarget=dns` (or `proto=tcp`) followed by `drop`, only DNS to the Qubes DNS addresses on port 53 leaves the firewall now. Current main still forwards UDP (or TCP) to any address and port.

I ran current main (`80bdb884`) and this branch (`9a2b99ed`) on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with a Fedora 44 client behind the firewall. The netvm has no uplink: it serves DNS on 10.139.1.1, a UDP echo and HTTP on 198.51.100.7, and records every frame the firewall sends it.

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

On main the client's own queries to the root DNS servers went out too; with #243 they are dropped.

Everything else gave the same results on both builds: default rules (DNS over UDP and TCP, HTTP, UDP echo, TCP connect, ping), a rule change with `qvm-firewall` while the firewall runs, `accept specialtarget=dns` without `proto=`, `accept proto=udp dstports=9999` with `accept proto=icmp`, and `dsthost=` drop and accept rules. I also merged main, #243 and #244 locally (only `qubes-firewall.sha256` conflicts) and got the same results on that build.

The image I built from the head with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR (`f6105eb7...`). Since #241 was merged, the branch conflicts with main only in that file. I'll close #242 in favour of this PR.

Full traces of the runs above (verbatim; only lab host names removed):

<details><summary>#238 point 1, <code>accept proto=udp specialtarget=dns</code>, <code>drop</code>: main, then #243</summary>

```text
### pass A-238udp-main  topology=normal  kernel=e2e-mv2t-main  dns-silent=0  2026-12-13T15:57:12Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 411, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnsudp:10.139.1.2:example.com            -> no reply (TimeoutError)
dnstcp:10.139.1.1:example.com            -> no reply (TimeoutError)
udp:198.51.100.7:9999:A-ext-9999         -> reply b'echo:A-ext-9999'
udp:198.51.100.7:53:A-ext-53             -> no reply (TimeoutError)
udp:10.139.1.1:9999:A-dns-9999           -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177452.289 vif411.0 UDP 10.137.0.7:59734 > 10.139.1.1:53 payload=b'\xb1T\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797177452.290 vif411.0 UDP 10.137.0.7:51132 > 10.139.1.2:53 payload=b'\xc6G\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797177458.303 vif411.0 UDP 10.137.0.7:21252 > 198.51.100.7:9999 payload=b'A-ext-9999'
1797177458.304 vif411.0 UDP 10.137.0.7:12203 > 198.51.100.7:53 payload=b'A-ext-53'
1797177459.873 vif411.0 UDP 10.137.0.7:32164 > 192.36.148.17:53 payload=b'\x92\xab\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177460.249 vif411.0 UDP 10.137.0.7:12004 > 192.112.36.4:53 payload=b'c\xb4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177460.307 vif411.0 UDP 10.137.0.7:8906 > 10.139.1.1:9999 payload=b'A-dns-9999'
1797177460.626 vif411.0 UDP 10.137.0.7:9497 > 199.7.83.42:53 payload=b'\xa0a\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177461.003 vif411.0 UDP 10.137.0.7:7605 > 198.41.0.4:53 payload=b'\xda\xaf\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177461.380 vif411.0 UDP 10.137.0.7:22282 > 192.112.36.4:53 payload=b'F\xd5\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177462.133 vif411.0 UDP 10.137.0.7:56440 > 193.0.14.129:53 payload=b'5\xb9\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177462.510 vif411.0 UDP 10.137.0.7:40234 > 170.247.170.2:53 payload=b'\x8d$\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177462.887 vif411.0 UDP 10.137.0.7:32371 > 198.97.190.53:53 payload=b'R\xcd\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177463.263 vif411.0 UDP 10.137.0.7:62682 > 192.203.230.10:53 payload=b'\xf2?\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177463.640 vif411.0 UDP 10.137.0.7:54178 > 198.97.190.53:53 payload=b'%g\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177464.393 vif411.0 UDP 10.137.0.7:33858 > 192.58.128.30:53 payload=b'\x84n\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177464.769 vif411.0 UDP 10.137.0.7:24517 > 192.36.148.17:53 payload=b'\x1df\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177465.523 vif411.0 UDP 10.137.0.7:47889 > 192.33.4.12:53 payload=b'h\x1c\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177465.900 vif411.0 UDP 10.137.0.7:38650 > 199.7.83.42:53 payload=b'\xdc\xe8\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177466.653 vif411.0 UDP 10.137.0.7:64840 > 170.247.170.2:53 payload=b'\xcec\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177467.406 vif411.0 UDP 10.137.0.7:51206 > 192.5.5.241:53 payload=b'\xa7@\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177452.289 dns-udp from 10.137.0.7:59734 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 15:57:21]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:57:21]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:57:21]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:57:21]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:57:21]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:57:21]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:57:22] 2026-12-13T15:57:22-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:57:22] 2026-12-13T15:57:22-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-13 15:57:22] 2026-12-13T15:57:22-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:57:26] 2026-12-13T15:57:26-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 15:57:26] 0 udp dns any   accept
[2026-12-13 15:57:26] 1   any   drop
[2026-12-13 15:57:28] 2026-12-13T15:57:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:57:28] 2026-12-13T15:57:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-13 15:57:28] 2026-12-13T15:57:28-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:57:28] 2026-12-13T15:57:28-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass A-238udp-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T15:57:49Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 413, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnsudp:10.139.1.2:example.com            -> no reply (TimeoutError)
dnstcp:10.139.1.1:example.com            -> no reply (TimeoutError)
udp:198.51.100.7:9999:A-ext-9999         -> no reply (TimeoutError)
udp:198.51.100.7:53:A-ext-53             -> no reply (TimeoutError)
udp:10.139.1.1:9999:A-dns-9999           -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177488.571 vif413.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b';\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797177488.572 vif413.0 UDP 10.137.0.7:14816 > 10.139.1.2:53 payload=b'+\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177488.571 dns-udp from 10.137.0.7:25781 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 15:57:57]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:57:57]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:57:57]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:57:57]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:57:57]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:57:57]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:57:58] 2026-12-13T15:57:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:57:58] 2026-12-13T15:57:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-13 15:57:58] 2026-12-13T15:57:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:58:03] 2026-12-13T15:58:03-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 15:58:03] 0 udp dns any   accept
[2026-12-13 15:58:03] 1   any   drop
[2026-12-13 15:58:04] 2026-12-13T15:58:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:58:04] 2026-12-13T15:58:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-13 15:58:04] 2026-12-13T15:58:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:58:04] 2026-12-13T15:58:04-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
```

</details>

<details><summary>#238 point 1, <code>accept proto=tcp specialtarget=dns</code>, <code>drop</code>: main, then #243</summary>

```text
### pass AT-238tcp-main  topology=normal  kernel=e2e-mv2t-main  dns-silent=0  2026-12-13T15:59:04Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     tcp       -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 417, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mv2t-main/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
dnsudp:10.139.1.1:example.com            -> no reply (TimeoutError)
tcp:198.51.100.7:80                      -> connected
tcp:198.51.100.7:53                      -> no connection (ConnectionRefusedError)
tcp:10.139.1.1:9999                      -> no connection (ConnectionRefusedError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177563.426 vif417.0 TCP 10.137.0.7:4324 > 10.139.1.1:53 flags=S
1797177563.426 vif417.0 TCP 10.137.0.7:4324 > 10.139.1.1:53 flags=A
1797177563.427 vif417.0 TCP 10.137.0.7:4324 > 10.139.1.1:53 flags=AP
1797177563.428 vif417.0 TCP 10.137.0.7:4324 > 10.139.1.1:53 flags=A
1797177563.429 vif417.0 TCP 10.137.0.7:4324 > 10.139.1.1:53 flags=AF
1797177566.434 vif417.0 TCP 10.137.0.7:18513 > 198.51.100.7:80 flags=S
1797177566.434 vif417.0 TCP 10.137.0.7:18513 > 198.51.100.7:80 flags=A
1797177566.434 vif417.0 TCP 10.137.0.7:18513 > 198.51.100.7:80 flags=AF
1797177566.435 vif417.0 TCP 10.137.0.7:7981 > 198.51.100.7:53 flags=S
1797177566.436 vif417.0 TCP 10.137.0.7:63824 > 10.139.1.1:9999 flags=S
1797177566.437 vif417.0 TCP 10.137.0.7:18513 > 198.51.100.7:80 flags=A
--- DNS queries the test resolver in e2e-mv2t-net received
1797177563.428 dns-tcp from 10.137.0.7:4324 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 15:59:12]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:59:12]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:59:12]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:59:12]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:59:12]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:59:12]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:59:13] 2026-12-13T15:59:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:59:13] 2026-12-13T15:59:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=tcp specialtarget=dns"
[2026-12-13 15:59:13] 2026-12-13T15:59:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:59:17] 2026-12-13T15:59:17-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 15:59:17] 0 tcp dns any   accept
[2026-12-13 15:59:17] 1   any   drop
[2026-12-13 15:59:19] 2026-12-13T15:59:19-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:59:19] 2026-12-13T15:59:19-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=tcp specialtarget=dns"
[2026-12-13 15:59:19] 2026-12-13T15:59:19-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:59:19] 2026-12-13T15:59:19-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass AT-238tcp-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T15:59:33Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     tcp       -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 419, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
dnsudp:10.139.1.1:example.com            -> no reply (TimeoutError)
tcp:198.51.100.7:80                      -> no connection (TimeoutError)
tcp:198.51.100.7:53                      -> no connection (TimeoutError)
tcp:10.139.1.1:9999                      -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177592.831 vif419.0 TCP 10.137.0.7:25781 > 10.139.1.1:53 flags=S
1797177592.831 vif419.0 TCP 10.137.0.7:25781 > 10.139.1.1:53 flags=A
1797177592.831 vif419.0 TCP 10.137.0.7:25781 > 10.139.1.1:53 flags=AP
1797177592.832 vif419.0 TCP 10.137.0.7:25781 > 10.139.1.1:53 flags=A
1797177592.832 vif419.0 TCP 10.137.0.7:25781 > 10.139.1.1:53 flags=AF
--- DNS queries the test resolver in e2e-mv2t-net received
1797177592.831 dns-tcp from 10.137.0.7:25781 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 15:59:42]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:59:42]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:59:42]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:59:42]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 15:59:42]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 15:59:42]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 15:59:43] 2026-12-13T15:59:43-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:59:43] 2026-12-13T15:59:43-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=tcp specialtarget=dns"
[2026-12-13 15:59:43] 2026-12-13T15:59:43-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:59:47] 2026-12-13T15:59:47-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 15:59:47] 0 tcp dns any   accept
[2026-12-13 15:59:47] 1   any   drop
[2026-12-13 15:59:49] 2026-12-13T15:59:49-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 15:59:49] 2026-12-13T15:59:49-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept proto=tcp specialtarget=dns"
[2026-12-13 15:59:49] 2026-12-13T15:59:49-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 15:59:49] 2026-12-13T15:59:49-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
```

</details>

<details><summary>Regression on #243: default rules, live rule change, DNS-only, ports and ICMP, dsthost rules</summary>

```text
### pass C-normal-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T16:12:49Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 468, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
ping:198.51.100.7                        -> reply
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797178388.694 vif468.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\xde|\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797178388.696 vif468.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797178388.696 vif468.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797178388.696 vif468.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797178388.697 vif468.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797178388.697 vif468.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
1797178388.710 vif468.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797178388.710 vif468.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797178388.710 vif468.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797178388.711 vif468.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797178388.711 vif468.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797178388.712 vif468.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797178388.712 vif468.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=S
1797178388.713 vif468.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797178388.713 vif468.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=AF
1797178388.713 vif468.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797178388.715 vif468.0 ICMP 10.137.0.7 > 198.51.100.7
--- DNS queries the test resolver in e2e-mv2t-net received
1797178388.695 dns-udp from 10.137.0.7:25781 name=example.com -> 198.51.100.7
1797178388.696 dns-tcp from 10.137.0.7:14816 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:12:57]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:12:57]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:12:57]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:12:57]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:12:57]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:12:57]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:12:58] 2026-12-13T16:12:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:13:03] 2026-12-13T16:13:03-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:04] 2026-12-13T16:13:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:13:04] 2026-12-13T16:13:04-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### reload C-normal-pr243  topology=normal  firewall e2e-mv2t-fw kernel e2e-mv2t-pr243  2026-12-13T16:13:16Z
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-net:
  vif468.0 UDP 10.137.0.7:17292 > 192.33.4.12:53 payload=b'\xc8\xb2\x00\x10\x00\x01\x00\x00\x00\x00\x0
  vif468.0 UDP 10.137.0.7:27318 > 192.203.230.10:53 payload=b'\xbe%\x00\x10\x00\x01\x00\x00\x00\x00\x0
  vif468.0 TCP 10.137.0.7:3784 > 198.51.100.7:80 flags=S
  vif468.0 TCP 10.137.0.7:3784 > 198.51.100.7:80 flags=A
  vif468.0 TCP 10.137.0.7:3784 > 198.51.100.7:80 flags=AP
  vif468.0 TCP 10.137.0.7:3784 > 198.51.100.7:80 flags=A
  vif468.0 TCP 10.137.0.7:3784 > 198.51.100.7:80 flags=AF
  vif468.0 UDP 10.137.0.7:32623 > 10.139.1.1:53 payload=b'\xa1\xe7\x01\x00\x00\x01\x00\x00\x00\x00\x00
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2t-net:
  vif468.0 UDP 10.137.0.7:19899 > 198.51.100.7:9999 payload=b'R-echo'
  vif468.0 TCP 10.137.0.7:38846 > 198.51.100.7:80 flags=S
  vif468.0 TCP 10.137.0.7:38846 > 198.51.100.7:80 flags=A
  vif468.0 TCP 10.137.0.7:38846 > 198.51.100.7:80 flags=AP
  vif468.0 TCP 10.137.0.7:38846 > 198.51.100.7:80 flags=A
  vif468.0 TCP 10.137.0.7:38846 > 198.51.100.7:80 flags=AF
  vif468.0 UDP 10.137.0.7:41380 > 10.139.1.1:53 payload=b'y.\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x
--- firewall console lines about rule changes
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:16] 
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
--
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:16] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
--
[2026-12-13 16:13:16] 2026-12-13T16:13:16-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:16] 0 udp  any [9999 - 9999]  drop
[2026-12-13 16:13:16] 1   any   accept
[2026-12-13 16:13:29] 2026-12-13T16:13:29-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.8/"
--
[2026-12-13 16:13:29] 2026-12-13T16:13:29-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:13:29] 0   any   accept

### pass D-dnsonly-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T16:01:32Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 425, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
udp:198.51.100.7:9999:D-echo             -> no reply (TimeoutError)
tcp:198.51.100.7:80                      -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177712.360 vif425.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x87\xad\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797177712.362 vif425.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797177712.362 vif425.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797177712.362 vif425.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797177712.362 vif425.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797177712.362 vif425.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
--- DNS queries the test resolver in e2e-mv2t-net received
1797177712.360 dns-udp from 10.137.0.7:25781 name=example.com -> 198.51.100.7
1797177712.362 dns-tcp from 10.137.0.7:14816 name=example.com -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:01:41]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:01:41]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:01:41]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:01:41]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:01:41]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:01:41]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:01:41] 2026-12-13T16:01:41-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:01:41] 2026-12-13T16:01:41-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept specialtarget=dns"
[2026-12-13 16:01:41] 2026-12-13T16:01:41-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:01:46] 2026-12-13T16:01:46-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:01:46] 0  dns any   accept
[2026-12-13 16:01:46] 1   any   drop
[2026-12-13 16:01:48] 2026-12-13T16:01:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:01:48] 2026-12-13T16:01:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=accept specialtarget=dns"
[2026-12-13 16:01:48] 2026-12-13T16:01:48-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:01:48] 2026-12-13T16:01:48-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass P-ports-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T16:02:50Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       9999     -               -          -       -
1   accept  -     icmp      -        -               -          -       -
2   drop    -     -         -        -               -          -       -
--- firewall domain: domid 432, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
udp:198.51.100.7:9999:P-echo             -> reply b'echo:P-echo'
udp:198.51.100.7:9998:P-other            -> no reply (TimeoutError)
ping:198.51.100.7                        -> reply
tcp:198.51.100.7:80                      -> no connection (TimeoutError)
dnsudp:10.139.1.1:example.com            -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177790.464 vif432.0 UDP 10.137.0.7:25781 > 198.51.100.7:9999 payload=b'P-echo'
1797177792.483 vif432.0 ICMP 10.137.0.7 > 198.51.100.7
--- DNS queries the test resolver in e2e-mv2t-net received
--- firewall console (new lines)
[2026-12-13 16:02:59]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:02:59]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:02:59]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:02:59]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:02:59]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:02:59]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:03:00] 2026-12-13T16:03:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:03:00] 2026-12-13T16:03:00-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0002" = "action=drop"
[2026-12-13 16:03:04] 2026-12-13T16:03:04-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:03:04] 2   any   drop
[2026-12-13 16:03:06] 2026-12-13T16:03:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:03:06] 2026-12-13T16:03:06-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0002" = "action=drop"
[2026-12-13 16:03:06] 2026-12-13T16:03:06-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass B-dnsup-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T16:04:05Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 438, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> reply b'echo:B-echo'
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797177865.794 vif438.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\xe2\xdc\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797177873.244 vif438.0 UDP 10.137.0.7:14816 > 202.12.27.33:53 payload=b'\xdd\xb4\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177873.621 vif438.0 UDP 10.137.0.7:54262 > 198.41.0.4:53 payload=b'\xe1\x11\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177873.846 vif438.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=S
1797177873.846 vif438.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=A
1797177873.847 vif438.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=AP
1797177873.848 vif438.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=A
1797177873.849 vif438.0 TCP 10.137.0.7:37580 > 198.51.100.7:80 flags=AF
1797177873.852 vif438.0 UDP 10.137.0.7:30132 > 198.51.100.7:9999 payload=b'B-echo'
1797177873.998 vif438.0 UDP 10.137.0.7:28681 > 193.0.14.129:53 payload=b'E\xfb\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177874.375 vif438.0 UDP 10.137.0.7:8927 > 198.41.0.4:53 payload=b'\x90k\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177875.128 vif438.0 UDP 10.137.0.7:55267 > 192.58.128.30:53 payload=b'R\xdf\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177875.505 vif438.0 UDP 10.137.0.7:45586 > 202.12.27.33:53 payload=b'y\xaa\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177876.258 vif438.0 UDP 10.137.0.7:30963 > 193.0.14.129:53 payload=b'ZZ\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177877.011 vif438.0 UDP 10.137.0.7:32500 > 192.112.36.4:53 payload=b'iY\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177877.388 vif438.0 UDP 10.137.0.7:53016 > 192.112.36.4:53 payload=b'\xd2\x96\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177878.141 vif438.0 UDP 10.137.0.7:60455 > 199.7.83.42:53 payload=b'\x98)\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177878.518 vif438.0 UDP 10.137.0.7:46986 > 192.5.5.241:53 payload=b'$\xa3\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
1797177878.895 vif438.0 UDP 10.137.0.7:17292 > 192.203.230.10:53 payload=b'@\xd3\x00\x10\x00\x01\x00\x00\x00\x00\x00\x01\x00\x00\x02\x00\x01\x00\x00)\x04\xd0\x00\x00\x80\x00\x00\x00'
--- DNS queries the test resolver in e2e-mv2t-net received
1797177865.795 dns-udp from 10.137.0.7:25781 name=evil.example -> 198.51.100.66
--- firewall console (new lines)
[2026-12-13 16:04:14]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:04:14]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:04:14]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:04:14]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:04:14]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:04:14]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:04:15] 2026-12-13T16:04:15-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:04:15] 2026-12-13T16:04:15-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:04:20] 2026-12-13T16:04:20-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:04:20] 0   evil.example   drop
[2026-12-13 16:04:21] 2026-12-13T16:04:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:04:21] 2026-12-13T16:04:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0000" = "action=drop dsthost=evil.example"
[2026-12-13 16:04:21] 2026-12-13T16:04:21-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8

### pass E-dnsup-pr243  topology=normal  kernel=e2e-mv2t-pr243  dns-silent=0  2026-12-13T16:08:07Z
--- client firewall (qvm-firewall e2e-mv2t-cli list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  good.example  -         -        -               -          -       -
1   drop    -             -         -        -               -          -       -
--- firewall domain: domid 454, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz",
f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8  /var/lib/qubes/vm-kernels/e2e-mv2t-pr243/vmlinuz
--- probes from e2e-mv2t-cli (10.137.0.8)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:E-echo             -> reply b'echo:E-echo'
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mv2t-net
1797178107.520 vif454.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'u\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04good\x07example\x00\x00\x01\x00\x01'
1797178107.521 vif454.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=S
1797178107.521 vif454.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=A
1797178107.521 vif454.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=AP
1797178107.521 vif454.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=A
1797178107.522 vif454.0 TCP 10.137.0.7:14816 > 198.51.100.7:80 flags=AF
1797178107.523 vif454.0 UDP 10.137.0.7:54262 > 198.51.100.7:9999 payload=b'E-echo'
--- DNS queries the test resolver in e2e-mv2t-net received
1797178107.521 dns-udp from 10.137.0.7:25781 name=good.example -> 198.51.100.7
--- firewall console (new lines)
[2026-12-13 16:08:16]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:08:16]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:08:16]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:08:16]                                           NetVM IP on uplink network: 10.137.0.6
[2026-12-13 16:08:16]                                           DNS primary resolver:       10.139.1.1
[2026-12-13 16:08:16]                                           DNS secondary resolver:     10.139.1.2
[2026-12-13 16:08:17] 2026-12-13T16:08:17-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:08:17] 2026-12-13T16:08:17-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:08:21] 2026-12-13T16:08:21-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.8
[2026-12-13 16:08:21] 1   any   drop
[2026-12-13 16:08:23] 2026-12-13T16:08:23-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/policy" = "drop"
[2026-12-13 16:08:23] 2026-12-13T16:08:23-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.8/0001" = "action=drop"
[2026-12-13 16:08:23] 2026-12-13T16:08:23-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.8
```

</details>

Full record with commands, versions, raw logs and packet captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/243.md

Written with AI assistance.

~~~~
