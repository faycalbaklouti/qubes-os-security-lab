A rule like `accept specialtarget=dns proto=udp` lets a qube send UDP to any address and port. Once `proto=` is set, `matches_proto` takes the `Some rule_proto` branch and never looks at `specialtarget`. Fixes #238.

The fix checks `specialtarget=dns` once (the destination is one of the DNS servers, TCP or UDP port 53) and ANDs that with the `proto=` and `dstports=` checks. The Linux qubes-firewall applies it the same way (`qubesagent/firewall.py`). The two `None, Some `dns` match arms go away, so the DNS condition is in one place. A `specialtarget=dns` rule with `proto=icmp` never matches. Rules without `specialtarget` behave exactly as before.

The second commit updates `qubes-firewall.sha256` (reproducible build with the project's Dockerfile: `1dca37bb...`). If #241 is merged first, the hash needs regenerating, and I'll rebase.

Not in this PR: what to do when a `dsthost=` name can't be resolved. That's a policy choice, so I asked about it in #239 first.

### Tested

End to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0-4.3.53`), with throwaway qubes: a Fedora 44 client, the Mirage firewall (PVH, 64 MB) and a netvm without uplink that serves DNS on 10.139.1.1, a UDP echo and HTTP. Every frame the firewall sent to the netvm was captured.

| Client rules and probe | `main` (`a2be6be5...`) | this PR (`1dca37bb...`) |
|---|---|---|
| `accept proto=udp specialtarget=dns`, `drop`: DNS over UDP to 10.139.1.1:53 | answered | answered |
| same rules: DNS over TCP to 10.139.1.1:53 | dropped | dropped |
| same rules: UDP to 198.51.100.7:9999, 198.51.100.7:53, 10.139.1.1:9999 | **all three forwarded** | dropped |
| `drop dsthost=evil.example`, `accept`, DNS not answering | rule skipped, SYN to evil.example's IP forwarded | same as `main` (not changed here) |
| default rules: DNS over UDP and TCP, HTTP, UDP echo, TCP connect | all work | all work |
| live `qvm-firewall` change (`drop proto=udp dstports=9999`) and reset | applied both times | applied both times |

What the netvm received from the firewall with `accept proto=udp specialtarget=dns`, `drop`:

```text
# main
UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b"'\x95\x01\x00\x00\x01..."   (DNS query)
UDP 10.137.0.9:14816 > 10.139.1.2:53 payload=b'\xe0\x08\x01\x00\x00\x01...'  (DNS query)
UDP 10.137.0.9:54262 > 198.51.100.7:9999 payload=b'A-ext-9999'
UDP 10.137.0.9:37580 > 198.51.100.7:53 payload=b'A-ext-53'
UDP 10.137.0.9:30132 > 10.139.1.1:9999 payload=b'A-dns-9999'
# this PR
UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b'4]\x01\x00\x00\x01...'         (DNS query)
UDP 10.137.0.9:14816 > 10.139.1.2:53 payload=b'\xb8d\x01\x00\x00\x01...'       (DNS query)
```

Both kernels were built with the project's Dockerfile. The `main` build gives `a2be6be5...`, the committed hash, so the image reproduces upstream's build. Full record, scripts and pcaps: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c0ed8da6d579199d05ac99f1469cf76bd08cf8a/proofs/mirage__qubes-mirage-firewall__242-mv2/README.md

<details><summary>#238 rules, main 1c582c8 (a2be6be5)</summary>

```text
$ case.sh e2e-mv2-fw-base A-238-base rules-A 0 $PROBES_A    # accept proto=udp specialtarget=dns; drop
### pass A-238-base  kernel=e2e-mv2-fw-base  dns-silent=0  2026-12-12T14:32:50Z
--- client firewall (qvm-firewall e2e-mv2-fclient list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 11, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-fw-base/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mv2-fw-base/vmlinuz
--- probes from e2e-mv2-fclient (10.137.0.10)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnsudp:10.139.1.2:example.com            -> no reply (TimeoutError)
dnstcp:10.139.1.1:example.com            -> no reply (TimeoutError)
udp:198.51.100.7:9999:A-ext-9999         -> reply b'echo:A-ext-9999'
udp:198.51.100.7:53:A-ext-53             -> no reply (TimeoutError)
udp:10.139.1.1:9999:A-dns-9999           -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.9) seen in e2e-mv2-fnet
1797085982.315 vif11.0 UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b"'\x95\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01"
1797085982.316 vif11.0 UDP 10.137.0.9:14816 > 10.139.1.2:53 payload=b'\xe0\x08\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797085988.327 vif11.0 UDP 10.137.0.9:54262 > 198.51.100.7:9999 payload=b'A-ext-9999'
1797085988.329 vif11.0 UDP 10.137.0.9:37580 > 198.51.100.7:53 payload=b'A-ext-53'
1797085990.331 vif11.0 UDP 10.137.0.9:30132 > 10.139.1.1:9999 payload=b'A-dns-9999'
--- firewall console (new lines)
[2026-12-12 14:32:51]                                           DNS secondary resolver:     10.139.1.2
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=10
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:10/vif:0
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [udp] UDP layer connected on 10.137.0.9/0
[2026-12-12 14:32:51] 2026-12-12T14:32:51-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.10"
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-ip" = "10.137.0.10"
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-gateway" = "10.137.0.9"
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=drop"
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:32:52] 2026-12-12T14:32:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:32:53] 2026-12-12T14:32:53-00:00: [INFO] [dispatcher] add client vif {domid=12;device_id=0} with IP 10.137.0.10
[2026-12-12 14:32:56] 2026-12-12T14:32:56-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=12 device_id=0
[2026-12-12 14:32:56] 2026-12-12T14:32:56-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 22
[2026-12-12 14:32:56] 2026-12-12T14:32:56-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:32:56] 2026-12-12T14:32:56-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:32:56] 2026-12-12T14:32:56-00:00: [INFO] [dispatcher] Client 12:0 (IP: 10.137.0.10) ready
[2026-12-12 14:32:56] 2026-12-12T14:32:56-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:32:56] 0 udp dns any   accept
[2026-12-12 14:32:56] 1   any   drop
2026-12-12T14:32:58-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:32:58] 2026-12-12T14:32:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:32:58] 2026-12-12T14:32:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-12 14:32:58] 2026-12-12T14:32:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=drop"
[2026-12-12 14:32:58] 2026-12-12T14:32:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:32:58] 2026-12-12T14:32:58-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.10
```

</details>

<details><summary>#238 rules, this branch 39f771f (1dca37bb)</summary>

```text
$ case.sh e2e-mv2-fw-new A-238-new rules-A 0 $PROBES_A    # accept proto=udp specialtarget=dns; drop
### pass A-238-new  kernel=e2e-mv2-fw-new  dns-silent=0  2026-12-12T14:34:43Z
--- client firewall (qvm-firewall e2e-mv2-fclient list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       -        dns             -          -       -
1   drop    -     -         -        -               -          -       -
--- firewall domain: domid 20, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-fw-new/vmlinuz",
1dca37bb70b57eca54da18b26464ea5b06c1ba1603dddae9db25cbc71244748b  /var/lib/qubes/vm-kernels/e2e-mv2-fw-new/vmlinuz
--- probes from e2e-mv2-fclient (10.137.0.10)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnsudp:10.139.1.2:example.com            -> no reply (TimeoutError)
dnstcp:10.139.1.1:example.com            -> no reply (TimeoutError)
udp:198.51.100.7:9999:A-ext-9999         -> no reply (TimeoutError)
udp:198.51.100.7:53:A-ext-53             -> no reply (TimeoutError)
udp:10.139.1.1:9999:A-dns-9999           -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.9) seen in e2e-mv2-fnet
1797086102.456 vif20.0 UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b'4]\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797086102.457 vif20.0 UDP 10.137.0.9:14816 > 10.139.1.2:53 payload=b'\xb8d\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
--- firewall console (new lines)
[2026-12-12 14:34:51] 2026-12-12T14:34:51-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 14:34:51] 2026-12-12T14:34:52-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:10/vif:0
[2026-12-12 14:34:51] 2026-12-12T14:34:52-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:34:51] 2026-12-12T14:34:52-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [udp] UDP layer connected on 10.137.0.9/0
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.10"
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-ip" = "10.137.0.10"
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-gateway" = "10.137.0.9"
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=drop"
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:52] 2026-12-12T14:34:52-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:53] 2026-12-12T14:34:53-00:00: [INFO] [dispatcher] add client vif {domid=21;device_id=0} with IP 10.137.0.10
[2026-12-12 14:34:56] 2026-12-12T14:34:56-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=21 device_id=0
[2026-12-12 14:34:56] 2026-12-12T14:34:56-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 22
[2026-12-12 14:34:56] 2026-12-12T14:34:56-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:34:56] 2026-12-12T14:34:56-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:34:56] 2026-12-12T14:34:56-00:00: [INFO] [dispatcher] Client 21:0 (IP: 10.137.0.10) ready
[2026-12-12 14:34:56] 2026-12-12T14:34:56-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:34:56] 0 udp dns any   accept
[2026-12-12 14:34:56] 1   any   drop
2026-12-12T14:34:58-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept proto=udp specialtarget=dns"
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=drop"
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:58] 2026-12-12T14:34:58-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.10
```

</details>

<details><summary>Unresolved drop rule, DNS silent (unchanged), main</summary>

```text
$ case.sh e2e-mv2-fw-base B-dnsdown-base rules-B 1 $PROBES_B    # drop dsthost=evil.example; accept
### pass B-dnsdown-base  kernel=e2e-mv2-fw-base  dns-silent=1  2026-12-12T14:33:18Z
--- client firewall (qvm-firewall e2e-mv2-fclient list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 13, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-fw-base/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mv2-fw-base/vmlinuz
--- probes from e2e-mv2-fclient (10.137.0.10)
tcp:198.51.100.66:80                     -> no connection (OSError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.9) seen in e2e-mv2-fnet
1797086017.407 vif13.0 UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b'\x97O\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797086022.407 vif13.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086022.408 vif13.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086022.408 vif13.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086022.408 vif13.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086022.408 vif13.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086022.428 vif13.0 UDP 10.137.0.9:54262 > 10.139.1.1:53 payload=b'\xfe\xd8\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=A
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=A
1797086027.428 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=AP
1797086027.430 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=A
1797086027.430 vif13.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=AF
1797086027.431 vif13.0 UDP 10.137.0.9:30132 > 10.139.1.1:53 payload=b'c\xdb\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797086032.432 vif13.0 UDP 10.137.0.9:28681 > 198.51.100.7:9999 payload=b'B-echo'
--- firewall console (new lines)
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=10
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:10/vif:0
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [udp] UDP layer connected on 10.137.0.9/0
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.10"
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-ip" = "10.137.0.10"
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-gateway" = "10.137.0.9"
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=drop dsthost=evil.example"
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=accept"
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:33:27] 2026-12-12T14:33:27-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:33:28] 2026-12-12T14:33:28-00:00: [INFO] [dispatcher] add client vif {domid=14;device_id=0} with IP 10.137.0.10
[2026-12-12 14:33:32] 2026-12-12T14:33:32-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=14 device_id=0
[2026-12-12 14:33:32] 2026-12-12T14:33:32-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 22
[2026-12-12 14:33:32] 2026-12-12T14:33:32-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:33:32] 2026-12-12T14:33:32-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:33:32] 2026-12-12T14:33:32-00:00: [INFO] [dispatcher] Client 14:0 (IP: 10.137.0.10) ready
[2026-12-12 14:33:32] 2026-12-12T14:33:32-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:33:32] 0   evil.example   drop
[2026-12-12 14:33:32] 1   any   accept
2026-12-12T14:33:33-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:33:33] 2026-12-12T14:33:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:33:33] 2026-12-12T14:33:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=drop dsthost=evil.example"
[2026-12-12 14:33:33] 2026-12-12T14:33:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=accept"
[2026-12-12 14:33:33] 2026-12-12T14:33:33-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:33:33] 2026-12-12T14:33:33-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.10
[2026-12-12 14:33:42] 2026-12-12T14:33:42-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-12 14:33:47] 2026-12-12T14:33:47-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-12 14:33:52] 2026-12-12T14:33:52-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
```

</details>

<details><summary>Unresolved drop rule, DNS silent (unchanged), this branch</summary>

```text
$ case.sh e2e-mv2-fw-new B-dnsdown-new rules-B 1 $PROBES_B    # drop dsthost=evil.example; accept
### pass B-dnsdown-new  kernel=e2e-mv2-fw-new  dns-silent=1  2026-12-12T14:35:21Z
--- client firewall (qvm-firewall e2e-mv2-fclient list)
NO  ACTION  HOST          PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    evil.example  -         -        -               -          -       -
1   accept  -             -         -        -               -          -       -
--- firewall domain: domid 22, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-fw-new/vmlinuz",
1dca37bb70b57eca54da18b26464ea5b06c1ba1603dddae9db25cbc71244748b  /var/lib/qubes/vm-kernels/e2e-mv2-fw-new/vmlinuz
--- probes from e2e-mv2-fclient (10.137.0.10)
tcp:198.51.100.66:80                     -> no connection (OSError)
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:B-echo             -> no reply (TimeoutError)
--- waiting for capture to end
--- packets from the firewall (10.137.0.9) seen in e2e-mv2-fnet
1797086140.056 vif22.0 UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b'\xb3\xf8\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797086145.056 vif22.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086145.057 vif22.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086145.057 vif22.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086145.057 vif22.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086145.057 vif22.0 TCP 10.137.0.9:14816 > 198.51.100.66:80 flags=S
1797086145.106 vif22.0 UDP 10.137.0.9:54262 > 10.139.1.1:53 payload=b'\xda\xa0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=S
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=A
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=A
1797086150.107 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=AP
1797086150.109 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=A
1797086150.116 vif22.0 TCP 10.137.0.9:37580 > 198.51.100.7:80 flags=AF
1797086150.120 vif22.0 UDP 10.137.0.9:30132 > 10.139.1.1:53 payload=b'\x90~\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x04evil\x07example\x00\x00\x01\x00\x01'
1797086155.120 vif22.0 UDP 10.137.0.9:28681 > 198.51.100.7:9999 payload=b'B-echo'
--- firewall console (new lines)
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [udp] UDP layer connected on 10.137.0.9/0
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.10"
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-ip" = "10.137.0.10"
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-gateway" = "10.137.0.9"
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=drop dsthost=evil.example"
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=accept"
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:35:29] 2026-12-12T14:35:29-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:35:30] 2026-12-12T14:35:30-00:00: [INFO] [dispatcher] add client vif {domid=23;device_id=0} with IP 10.137.0.10
[2026-12-12 14:35:34] 2026-12-12T14:35:34-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=23 device_id=0
[2026-12-12 14:35:34] 2026-12-12T14:35:34-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 22
[2026-12-12 14:35:34] 2026-12-12T14:35:34-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:35:34] 2026-12-12T14:35:34-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:35:34] 2026-12-12T14:35:34-00:00: [INFO] [dispatcher] Client 23:0 (IP: 10.137.0.10) ready
[2026-12-12 14:35:34] 2026-12-12T14:35:34-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:35:34] 0   evil.example   drop
[2026-12-12 14:35:34] 1   any   accept
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=drop dsthost=evil.example"
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0001" = "action=accept"
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:35:36] 2026-12-12T14:35:36-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.10
2026-12-12T14:35:45-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-12 14:35:50] 2026-12-12T14:35:50-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
[2026-12-12 14:35:55] 2026-12-12T14:35:55-00:00: [WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
```

</details>

<details><summary>Regression: default rules and live qvm-firewall reload, main</summary>

```text
$ case.sh e2e-mv2-fw-base C-normal-base - 0 $PROBES_C; reload.sh C-normal-base
### pass C-normal-base  kernel=e2e-mv2-fw-base  dns-silent=0  2026-12-12T14:33:56Z
--- client firewall (qvm-firewall e2e-mv2-fclient list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 18, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-fw-base/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mv2-fw-base/vmlinuz
--- probes from e2e-mv2-fclient (10.137.0.10)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.9) seen in e2e-mv2-fnet
1797086054.178 vif18.0 UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b'\xf2:\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797086054.180 vif18.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=S
1797086054.180 vif18.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=A
1797086054.180 vif18.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=AP
1797086054.180 vif18.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=A
1797086054.180 vif18.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=AF
1797086054.195 vif18.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=S
1797086054.195 vif18.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=A
1797086054.195 vif18.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=AP
1797086054.196 vif18.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=A
1797086054.196 vif18.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=AF
1797086054.198 vif18.0 UDP 10.137.0.9:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797086054.198 vif18.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=S
1797086054.198 vif18.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=A
1797086054.198 vif18.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=AF
1797086054.199 vif18.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=A
--- firewall console (new lines)
[2026-12-12 14:34:03]                                           NetVM IP on uplink network: 10.137.0.8
[2026-12-12 14:34:03]                                           Our IP on client networks:  10.137.0.9
[2026-12-12 14:34:03]                                           DNS primary resolver:       10.139.1.1
[2026-12-12 14:34:03]                                           DNS secondary resolver:     10.139.1.2
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=10
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:10/vif:0
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:34:03] 2026-12-12T14:34:03-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:34:04] 2026-12-12T14:34:03-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [udp] UDP layer connected on 10.137.0.9/0
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.10"
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-ip" = "10.137.0.10"
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-gateway" = "10.137.0.9"
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept"
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:34:04] 2026-12-12T14:34:04-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:34:05] 2026-12-12T14:34:05-00:00: [INFO] [dispatcher] add client vif {domid=19;device_id=0} with IP 10.137.0.10
[2026-12-12 14:34:08] 2026-12-12T14:34:08-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=19 device_id=0
[2026-12-12 14:34:08] 2026-12-12T14:34:08-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 22
[2026-12-12 14:34:08] 2026-12-12T14:34:08-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:34:08] 2026-12-12T14:34:08-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:34:08] 2026-12-12T14:34:08-00:00: [INFO] [dispatcher] Client 19:0 (IP: 10.137.0.10) ready
[2026-12-12 14:34:08] 2026-12-12T14:34:08-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:34:08] 0   any   accept
[2026-12-12 14:34:10] 2026-12-12T14:34:10-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:34:10] 2026-12-12T14:34:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:34:10] 2026-12-12T14:34:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept"
[2026-12-12 14:34:10] 2026-12-12T14:34:10-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:34:10] 2026-12-12T14:34:10-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.10
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2-fnet:
  vif18.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=S
  vif18.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=A
  vif18.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=AP
  vif18.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=A
  vif18.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=AF
  vif18.0 UDP 10.137.0.9:8927 > 10.139.1.1:53 payload=b'\x86@\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2-fnet:
  vif18.0 UDP 10.137.0.9:55267 > 198.51.100.7:9999 payload=b'R-echo'
  vif18.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=S
  vif18.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=A
  vif18.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=AP
  vif18.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=A
  vif18.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=AF
  vif18.0 UDP 10.137.0.9:30963 > 10.139.1.1:53 payload=b'\x16\xe8\x01\x00\x00\x01\x00\x00\x00\x00\x00\
--- firewall console lines about rule changes
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:34:21] 
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
--
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:34:21] 0 udp  any [9999 - 9999]  drop
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
--
[2026-12-12 14:34:21] 2026-12-12T14:34:21-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:34:21] 0 udp  any [9999 - 9999]  drop
[2026-12-12 14:34:21] 1   any   accept
[2026-12-12 14:34:33] 2026-12-12T14:34:33-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
--
[2026-12-12 14:34:33] 2026-12-12T14:34:33-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:34:33] 0   any   accept
```

</details>

<details><summary>Regression: default rules and live qvm-firewall reload, this branch</summary>

```text
$ case.sh e2e-mv2-fw-new C-normal-new - 0 $PROBES_C; reload.sh C-normal-new
### pass C-normal-new  kernel=e2e-mv2-fw-new  dns-silent=0  2026-12-12T14:35:58Z
--- client firewall (qvm-firewall e2e-mv2-fclient list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 24, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-fw-new/vmlinuz",
1dca37bb70b57eca54da18b26464ea5b06c1ba1603dddae9db25cbc71244748b  /var/lib/qubes/vm-kernels/e2e-mv2-fw-new/vmlinuz
--- probes from e2e-mv2-fclient (10.137.0.10)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.9) seen in e2e-mv2-fnet
1797086177.568 vif24.0 UDP 10.137.0.9:25781 > 10.139.1.1:53 payload=b'\x9c[\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797086177.569 vif24.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=S
1797086177.569 vif24.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=A
1797086177.569 vif24.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=AP
1797086177.570 vif24.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=A
1797086177.570 vif24.0 TCP 10.137.0.9:14816 > 10.139.1.1:53 flags=AF
1797086177.585 vif24.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=S
1797086177.585 vif24.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=A
1797086177.585 vif24.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=AP
1797086177.586 vif24.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=A
1797086177.586 vif24.0 TCP 10.137.0.9:54262 > 198.51.100.7:80 flags=AF
1797086177.587 vif24.0 UDP 10.137.0.9:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797086177.588 vif24.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=S
1797086177.588 vif24.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=A
1797086177.588 vif24.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=AF
1797086177.588 vif24.0 TCP 10.137.0.9:30132 > 198.51.100.7:80 flags=A
--- firewall console (new lines)
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [net-xen channel] connect 0
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dao] Watching backend/vif
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [net-xen channel] [Frontend] Creating: id=0 domid=10
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [net-xen channel] [Frontend] Event channel: 6
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [net-xen channel] [Frontend] Connected to backend dom:10/vif:0
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [ethernet] Connected Ethernet interface 00:16:3e:5e:6c:00
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [ARP] Sending gratuitous ARP for 10.137.0.9 (00:16:3e:5e:6c:00)
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [udp] UDP layer connected on 10.137.0.9/0
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/connected-ips" = "10.137.0.10"
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/connected-ips6" = ""
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-ip" = "10.137.0.10"
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/mapped-ip/10.137.0.10/visible-gateway" = "10.137.0.9"
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept"
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:36:07] 2026-12-12T14:36:07-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:36:08] 2026-12-12T14:36:08-00:00: [INFO] [dispatcher] add client vif {domid=25;device_id=0} with IP 10.137.0.10
[2026-12-12 14:36:11] 2026-12-12T14:36:11-00:00: [INFO] [net-xen channel] [Backend] Creating: domid=25 device_id=0
[2026-12-12 14:36:11] 2026-12-12T14:36:11-00:00: [INFO] [net-xen channel] [Backend] Bound to event channel: 22
[2026-12-12 14:36:11] 2026-12-12T14:36:11-00:00: [INFO] [net-xen channel] [Backend] Connected to frontend
[2026-12-12 14:36:11] 2026-12-12T14:36:11-00:00: [INFO] [ethernet] Connected Ethernet interface fe:ff:ff:ff:ff:ff
[2026-12-12 14:36:11] 2026-12-12T14:36:11-00:00: [INFO] [dispatcher] Client 25:0 (IP: 10.137.0.10) ready
[2026-12-12 14:36:11] 2026-12-12T14:36:11-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:36:11] 0   any   accept
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/0000" = "action=accept"
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10" = ""
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [dispatcher] QubesDB has changed but not the situation of our netvm!
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [dispatcher] Waiting for netvm changes to "/qubes-gateway"...
[2026-12-12 14:36:13] 2026-12-12T14:36:13-00:00: [INFO] [dispatcher] Rules did not change for 10.137.0.10
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2-fnet:
  vif24.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=S
  vif24.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=A
  vif24.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=AP
  vif24.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=A
  vif24.0 TCP 10.137.0.9:28681 > 198.51.100.7:80 flags=AF
  vif24.0 UDP 10.137.0.9:8927 > 10.139.1.1:53 payload=b'&6\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mv2-fnet:
  vif24.0 UDP 10.137.0.9:55267 > 198.51.100.7:9999 payload=b'R-echo'
  vif24.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=S
  vif24.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=A
  vif24.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=AP
  vif24.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=A
  vif24.0 TCP 10.137.0.9:45586 > 198.51.100.7:80 flags=AF
  vif24.0 UDP 10.137.0.9:30963 > 10.139.1.1:53 payload=b'j\xb8\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00
--- firewall console lines about rule changes
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:36:24] 
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
--
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:36:24] 0 udp  any [9999 - 9999]  drop
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.10/policy" = "drop"
--
[2026-12-12 14:36:24] 2026-12-12T14:36:24-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:36:24] 0 udp  any [9999 - 9999]  drop
[2026-12-12 14:36:24] 1   any   accept
[2026-12-12 14:36:36] 2026-12-12T14:36:36-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.10/"
--
[2026-12-12 14:36:36] 2026-12-12T14:36:36-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.10
[2026-12-12 14:36:36] 0   any   accept
```

</details>

