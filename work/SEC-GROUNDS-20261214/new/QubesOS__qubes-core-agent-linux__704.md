Fixes two bugs in `FirewallWorker` (`qubesagent/firewall.py`) that leave existing connections open when `qvm-firewall` rules are tightened on a running qube. These rules are enforced in the firewall qube, outside the client, so a compromised client should lose blocked access as soon as the rules change; with these bugs it keeps connections it opened before. In the bare-metal test below, the server still got 3300 bytes on the old TCP connection after the rules were tightened, and none with this PR.

Because the `forward` chain accepts `ct state established,related` before per-VM rules, tightening rules relies on `qubes-firewall` to delete newly blocked `conntrack` entries.

### Change

- Compare port-range bounds (`dstports`) and `dport` as integers instead of strings (`'2000' <= '18080' <= '20000'` was `False` lexicographically), raising `RuleParseError` on invalid ranges.
- Parse portless protocols (`icmp`, `icmpv6`, `gre`, numeric `unknown`) and `[OFFLOAD]` entries in `conntrack_get_connections()`, stopping at the reply tuple, and pass `--icmp-type` / `--icmpv6-type` (or omit `--dport`) in `conntrack_drop()`.
- Strip IPv6 link-local `%zone` suffixes and match Qubes virtual DNS (`10.139.1.1`/`2`, recorded pre-DNAT in `conntrack`) in `is_blocked()`.

### Tested

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with this commit built into `qubes-core-agent` 4.3.48 RPMs and installed in the firewall qube's template. `qubesagent/firewall.py` is the same in `main` and `release4.3`, so the tested file is identical to this head ([backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/backport-equivalence.txt)). A client kept a TCP connection to port 18080 open and kept pinging, then its rules were tightened to `drop proto=tcp dstports=2000-20000` and `drop proto=icmp`.

| After tightening (~21 s window) | Stock 4.3.48 | With this PR |
|---|---|---|
| Old conntrack entries (tcp/18080 `[OFFLOAD]`, icmp) | still there | removed |
| Bytes the server got on the old TCP connection | 3300 | 0 |
| Ping replies on the old flow | 33 | 0 |
| New connection | refused | refused |
| New connection after `qvm-firewall reset` | works | works |

```
# stock 4.3.48
server: receives between tighten+5s and reset: 33 bytes: 3300
client: ping replies between tighten+5s and reset: 33
# with this PR
server: receives between tighten+5s and reset: 0 bytes: 0
client: ping replies between tighten+5s and reset: 0
```

The IPv6 `%zone` and virtual-DNS parts are covered by unit tests only. GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3155691761). Full logs: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md). Qube names in the traces are shortened to `test-*`.

<details><summary>Before: stock qubes-core-agent 4.3.48 in the firewall qube</summary>

```
### run stock: fw test-fws template fedora-44-xfce  [2026-12-12T19:45:44Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
6.18.66-2.qubes.fc41.x86_64
server (test-up as seen by fw) ip: 10.137.0.8; client ip 10.137.0.13
### fw package and file under test  [2026-12-12T19:46:11Z]
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
conntrack-tools-1.4.9-2.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
1c7f00bc60cbb5b6d240e46fa70815665607ccc0cb4e8f8f96eb90005c75396d  /usr/lib/python3.14/site-packages/qubesagent/firewall.py
active
LISTEN 0      8            0.0.0.0:18080      0.0.0.0:*   
4
### rules before (default: accept all)  [2026-12-12T19:46:13Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
connected sport 37206
### phase 1: before tightening (8 s)  [2026-12-12T19:46:22Z]
server bytes: 1800  fw out tcp/18080 pkts: 2  fw out icmp pkts: 20
tcp      6 src=10.137.0.13 dst=10.137.0.8 sport=37206 dport=18080 src=10.137.0.8 dst=10.137.0.10 sport=18080 dport=37206 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
icmp     1 29 src=10.137.0.13 dst=10.137.0.8 type=8 code=0 id=48937 src=10.137.0.8 dst=10.137.0.10 type=0 code=0 id=48937 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
### tighten: drop tcp 2000-20000 and drop icmp, at the top of the list  [2026-12-12T19:46:23Z]
tighten time (epoch): 1797104783.190
NO  ACTION  HOST  PROTOCOL  PORT(S)     SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     tcp       2000-20000  -               -          -       -
1   drop    -     icmp      -           -               -          -       -
2   accept  -     -         -           -               -          -       -
Started qubes-firewall.service - Qubes firewall updater.
Reloading qubes-firewall.service - Qubes firewall updater...
Reloaded qubes-firewall.service - Qubes firewall updater.
Reloading qubes-firewall.service - Qubes firewall updater...
Reloaded qubes-firewall.service - Qubes firewall updater.
### phase 2: 15 s window starting 4 s after tightening  [2026-12-12T19:46:44Z]
server bytes received in window: 3100
tcp/18080 packets leaving fw in window: 0
icmp echo-requests leaving fw in window: 31
[conntrack in fw for the old flows]
tcp      6 src=10.137.0.13 dst=10.137.0.8 sport=37206 dport=18080 src=10.137.0.8 dst=10.137.0.10 sport=18080 dport=37206 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
icmp     1 29 src=10.137.0.13 dst=10.137.0.8 type=8 code=0 id=48937 src=10.137.0.8 dst=10.137.0.10 type=0 code=0 id=48937 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
(end)
### new connection after tightening (expect refused/timeout on both stock and patched)  [2026-12-12T19:46:44Z]
OSError: [Errno 113] No route to host
### regression: reset rules -> a new connection works again  [2026-12-12T19:46:44Z]
reset time (epoch): 1797104804.686
NEW CONNECTION OPENED
2 packets transmitted, 2 received, 0% packet loss, time 1056ms
### after the rules were tightened: from 1797104783.190 + 5 s to the reset at 1797104804.686  [2026-12-12T19:47:09Z]
server: receives between tighten+5s and reset: 33 bytes: 3300
client: ping replies between tighten+5s and reset: 33
### client side results  [2026-12-12T19:47:09Z]
connected sport 37206
sends 90 error None
90 packets transmitted, 90 received, 0% packet loss, time 44858ms
rtt min/avg/max/mdev = 0.236/0.558/0.884/0.094 ms
active
(journal errors end)
### end stock  [2026-12-12T19:47:10Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-agent 4.3.48 with this PR (same steps)</summary>

```
### run pr704: fw test-f704 template test-t704  [2026-12-12T19:47:10Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
6.18.66-2.qubes.fc41.x86_64
server (test-up as seen by fw) ip: 10.137.0.8; client ip 10.137.0.13
### fw package and file under test  [2026-12-12T19:47:20Z]
qubes-core-agent-4.3.48-1.pr704.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.pr704.fc44.noarch
conntrack-tools-1.4.9-2.fc44.x86_64
nftables-1.1.6-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
475c82bdc270f6b2da838cc823e8bb61cb93a7ffcef69134f5b87a3b81cc4084  /usr/lib/python3.14/site-packages/qubesagent/firewall.py
active
LISTEN 0      8            0.0.0.0:18080      0.0.0.0:*   
4
### rules before (default: accept all)  [2026-12-12T19:47:22Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
connected sport 46094
### phase 1: before tightening (8 s)  [2026-12-12T19:47:32Z]
server bytes: 1800  fw out tcp/18080 pkts: 2  fw out icmp pkts: 20
icmp     1 29 src=10.137.0.13 dst=10.137.0.8 type=8 code=0 id=48939 src=10.137.0.8 dst=10.137.0.15 type=0 code=0 id=48939 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
tcp      6 src=10.137.0.13 dst=10.137.0.8 sport=46094 dport=18080 src=10.137.0.8 dst=10.137.0.15 sport=18080 dport=46094 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
### tighten: drop tcp 2000-20000 and drop icmp, at the top of the list  [2026-12-12T19:47:33Z]
tighten time (epoch): 1797104853.323
NO  ACTION  HOST  PROTOCOL  PORT(S)     SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     tcp       2000-20000  -               -          -       -
1   drop    -     icmp      -           -               -          -       -
2   accept  -     -         -           -               -          -       -
Starting qubes-firewall.service - Qubes firewall updater...
Started qubes-firewall.service - Qubes firewall updater.
Reloading qubes-firewall.service - Qubes firewall updater...
Reloaded qubes-firewall.service - Qubes firewall updater.
### phase 2: 15 s window starting 4 s after tightening  [2026-12-12T19:47:54Z]
server bytes received in window: 0
tcp/18080 packets leaving fw in window: 0
icmp echo-requests leaving fw in window: 0
[conntrack in fw for the old flows]
(end)
### new connection after tightening (expect refused/timeout on both stock and patched)  [2026-12-12T19:47:54Z]
OSError: [Errno 113] No route to host
### regression: reset rules -> a new connection works again  [2026-12-12T19:47:55Z]
reset time (epoch): 1797104875.318
NEW CONNECTION OPENED
2 packets transmitted, 2 received, 0% packet loss, time 1031ms
### after the rules were tightened: from 1797104853.323 + 5 s to the reset at 1797104875.318  [2026-12-12T19:48:19Z]
server: receives between tighten+5s and reset: 0 bytes: 0
client: ping replies between tighten+5s and reset: 0
### client side results  [2026-12-12T19:48:20Z]
connected sport 46094
sends 90 error None
22 packets transmitted, 21 received, +1 errors, 4.54545% packet loss, time 10588ms
rtt min/avg/max/mdev = 0.243/0.520/0.715/0.130 ms
active
(journal errors end)
### end pr704  [2026-12-12T19:48:20Z]
```

Full log: [after-pr704.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/logs/after-pr704.txt)

</details>

Fixes QubesOS/qubes-issues#11321

Written with AI assistance.
