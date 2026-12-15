`my_nat.ml` picks NAT and internal DNS source ports with `Stdlib.Random.int`. Nothing seeds `Stdlib.Random` in the unikernel, so the ports follow the same sequence after every boot.

This changes `pick_port` to `1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate`, the same call mirage-tcpip uses for its initial local port. `Randomconv.int` retries values outside the bound instead of taking a modulo, so every port in 1024-65534 is equally likely. `randomconv` is already a dependency through `tcpip`, and `my_dns.ml` already uses `Mirage_crypto_rng`, which the generated `mirage/main.ml` initializes before `Unikernel.start`.

Fixes #240

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with a throwaway client, the Mirage firewall and a netvm, capturing in the netvm. The kernel is this branch built with the project's Dockerfile (`0c3a2aa7...`, same as the committed hash, built twice).

| Kernel | Boot | NAT source ports of the first five connections |
|---|---|---|
| `main` | 1 | 25781 14816 54262 37580 30132 |
| `main` | 2 | 25781 14816 54262 37580 30132 |
| `main` | 3 | 25781 14816 54262 37580 30132 |
| this PR | 1 | 58528 36315 51187 65486 40434 |
| this PR | 2 | 18528 45229 38517 63494 63631 |
| this PR | 3 | 46060 55158 48021 5414 56005 |

DNS over UDP and TCP, HTTP, UDP echo and a TCP connect work on every boot, and a rule change with `qvm-firewall` takes effect while running. A small harness that draws 12.9 million ports each way shows why the modulo is avoided: `generate 2` plus `mod 64511` makes ports 1024-2048 twice as likely, `Randomconv.int` doesn't.

```text
old (generate 2, mod 64511): 12902200 draws, ports seen 1024..65534, mean hits per port: 1024-2048 393.5, 2049-65534 196.9, ratio 2.00
new (Randomconv.int ~bound:64511): 12902200 draws, ports seen 1024..65534, mean hits per port: 1024-2048 200.4, 2049-65534 200.0, ratio 1.00
```

`ocamlformat --check` (0.27.0) is clean. Not tested with a real uplink. Full record with commands, versions and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/README.md

#242 also changes `qubes-firewall.sha256`, so whichever PR is merged second needs that hash regenerated. I'll rebase and rebuild this one if #242 goes in first.

Full traces of the runs above (verbatim; only lab host names removed). The NAT source ports in the table are the first five ports in each capture.

<details><summary><code>main</code>: boots 1, 2 and 3 (same source ports)</summary>

```text
### pass D-stock-boot1  kernel=e2e-mf241-stock  dns-silent=0  2026-12-12T12:10:33Z
--- client firewall (qvm-firewall e2e-mf241-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 1340, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz
--- probes from e2e-mf241-client (10.137.0.11)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mf241-net
1797077450.327 vif1340.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'@\x89\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797077450.328 vif1340.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797077450.329 vif1340.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797077450.329 vif1340.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797077450.331 vif1340.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797077450.331 vif1340.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
1797077450.351 vif1340.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797077450.351 vif1340.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797077450.351 vif1340.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797077450.351 vif1340.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797077450.352 vif1340.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797077450.354 vif1340.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797077450.354 vif1340.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=S
1797077450.354 vif1340.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797077450.354 vif1340.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=AF
1797077450.355 vif1340.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
```

Full file (firewall console included): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-stock-boot1/run.txt

```text
### pass D-stock-boot2  kernel=e2e-mf241-stock  dns-silent=0  2026-12-12T12:10:57Z
--- client firewall (qvm-firewall e2e-mf241-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 1344, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz
--- probes from e2e-mf241-client (10.137.0.11)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mf241-net
1797077484.602 vif1344.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'`\xef\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797077484.604 vif1344.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797077484.605 vif1344.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797077484.605 vif1344.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797077484.606 vif1344.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797077484.606 vif1344.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
1797077484.646 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797077484.649 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=R
1797077484.649 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797077484.652 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797077484.652 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797077484.654 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797077484.657 vif1344.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797077484.660 vif1344.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797077484.662 vif1344.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=S
1797077484.664 vif1344.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797077484.664 vif1344.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=AF
1797077484.666 vif1344.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
```

Full file (firewall console included): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-stock-boot2/run.txt

```text
### pass D-stock-boot3  kernel=e2e-mf241-stock  dns-silent=0  2026-12-12T12:11:33Z
--- client firewall (qvm-firewall e2e-mf241-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 1348, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz
--- probes from e2e-mf241-client (10.137.0.11)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mf241-net
1797077520.568 vif1348.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b'\x8a\x04\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797077520.570 vif1348.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=S
1797077520.570 vif1348.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797077520.570 vif1348.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AP
1797077520.571 vif1348.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=A
1797077520.571 vif1348.0 TCP 10.137.0.7:14816 > 10.139.1.1:53 flags=AF
1797077520.590 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797077520.590 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=R
1797077520.594 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=S
1797077520.594 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797077520.594 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AP
1797077520.595 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=A
1797077520.595 vif1348.0 TCP 10.137.0.7:54262 > 198.51.100.7:80 flags=AF
1797077520.597 vif1348.0 UDP 10.137.0.7:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797077520.597 vif1348.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=S
1797077520.598 vif1348.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
1797077520.598 vif1348.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=AF
1797077520.598 vif1348.0 TCP 10.137.0.7:30132 > 198.51.100.7:80 flags=A
```

Full file (firewall console included): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-stock-boot3/run.txt

</details>

<details><summary>This PR: boots 1, 2 and 3, then a live rule change with <code>qvm-firewall</code></summary>

```text
### pass D-241rc-boot1  kernel=e2e-mf241-new  dns-silent=0  2026-12-12T12:14:55Z
--- client firewall (qvm-firewall e2e-mf241-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 1354, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz
--- probes from e2e-mf241-client (10.137.0.11)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mf241-net
1797077722.009 vif1354.0 UDP 10.137.0.7:58528 > 10.139.1.1:53 payload=b'\xb6\x90\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797077722.011 vif1354.0 TCP 10.137.0.7:36315 > 10.139.1.1:53 flags=S
1797077722.011 vif1354.0 TCP 10.137.0.7:36315 > 10.139.1.1:53 flags=A
1797077722.011 vif1354.0 TCP 10.137.0.7:36315 > 10.139.1.1:53 flags=AP
1797077722.012 vif1354.0 TCP 10.137.0.7:36315 > 10.139.1.1:53 flags=A
1797077722.012 vif1354.0 TCP 10.137.0.7:36315 > 10.139.1.1:53 flags=AF
1797077722.045 vif1354.0 TCP 10.137.0.7:51187 > 198.51.100.7:80 flags=S
1797077722.046 vif1354.0 TCP 10.137.0.7:51187 > 198.51.100.7:80 flags=A
1797077722.046 vif1354.0 TCP 10.137.0.7:51187 > 198.51.100.7:80 flags=AP
1797077722.047 vif1354.0 TCP 10.137.0.7:51187 > 198.51.100.7:80 flags=A
1797077722.048 vif1354.0 TCP 10.137.0.7:51187 > 198.51.100.7:80 flags=AF
1797077722.050 vif1354.0 UDP 10.137.0.7:65486 > 198.51.100.7:9999 payload=b'C-echo'
1797077722.051 vif1354.0 TCP 10.137.0.7:40434 > 198.51.100.7:80 flags=S
1797077722.052 vif1354.0 TCP 10.137.0.7:40434 > 198.51.100.7:80 flags=A
1797077722.053 vif1354.0 TCP 10.137.0.7:40434 > 198.51.100.7:80 flags=AF
1797077722.053 vif1354.0 TCP 10.137.0.7:40434 > 198.51.100.7:80 flags=A
```

Full file (firewall console included): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-241rc-boot1/run.txt

```text
### pass D-241rc-boot2  kernel=e2e-mf241-new  dns-silent=0  2026-12-12T12:15:29Z
--- client firewall (qvm-firewall e2e-mf241-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 1358, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz
--- probes from e2e-mf241-client (10.137.0.11)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mf241-net
1797077756.915 vif1358.0 UDP 10.137.0.7:18528 > 10.139.1.1:53 payload=b'\xdb\xc0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797077756.919 vif1358.0 TCP 10.137.0.7:45229 > 10.139.1.1:53 flags=S
1797077756.919 vif1358.0 TCP 10.137.0.7:45229 > 10.139.1.1:53 flags=A
1797077756.919 vif1358.0 TCP 10.137.0.7:45229 > 10.139.1.1:53 flags=AP
1797077756.919 vif1358.0 TCP 10.137.0.7:45229 > 10.139.1.1:53 flags=A
1797077756.919 vif1358.0 TCP 10.137.0.7:45229 > 10.139.1.1:53 flags=AF
1797077757.003 vif1358.0 TCP 10.137.0.7:38517 > 198.51.100.7:80 flags=S
1797077757.004 vif1358.0 TCP 10.137.0.7:38517 > 198.51.100.7:80 flags=A
1797077757.004 vif1358.0 TCP 10.137.0.7:38517 > 198.51.100.7:80 flags=AP
1797077757.006 vif1358.0 TCP 10.137.0.7:38517 > 198.51.100.7:80 flags=A
1797077757.008 vif1358.0 TCP 10.137.0.7:38517 > 198.51.100.7:80 flags=AF
1797077757.013 vif1358.0 UDP 10.137.0.7:63494 > 198.51.100.7:9999 payload=b'C-echo'
1797077757.015 vif1358.0 TCP 10.137.0.7:63631 > 198.51.100.7:80 flags=S
1797077757.016 vif1358.0 TCP 10.137.0.7:63631 > 198.51.100.7:80 flags=A
1797077757.016 vif1358.0 TCP 10.137.0.7:63631 > 198.51.100.7:80 flags=AF
1797077757.016 vif1358.0 TCP 10.137.0.7:63631 > 198.51.100.7:80 flags=A
```

Full file (firewall console included): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-241rc-boot2/run.txt

```text
### pass D-241rc-boot3  kernel=e2e-mf241-new  dns-silent=0  2026-12-12T12:16:04Z
--- client firewall (qvm-firewall e2e-mf241-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 1360, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz",
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz
--- probes from e2e-mf241-client (10.137.0.11)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.7) seen in e2e-mf241-net
1797077789.162 vif1360.0 UDP 10.137.0.7:46060 > 10.139.1.1:53 payload=b'g4\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797077789.163 vif1360.0 TCP 10.137.0.7:55158 > 10.139.1.1:53 flags=S
1797077789.164 vif1360.0 TCP 10.137.0.7:55158 > 10.139.1.1:53 flags=A
1797077789.164 vif1360.0 TCP 10.137.0.7:55158 > 10.139.1.1:53 flags=AP
1797077789.165 vif1360.0 TCP 10.137.0.7:55158 > 10.139.1.1:53 flags=A
1797077789.165 vif1360.0 TCP 10.137.0.7:55158 > 10.139.1.1:53 flags=AF
1797077789.217 vif1360.0 TCP 10.137.0.7:48021 > 198.51.100.7:80 flags=S
1797077789.217 vif1360.0 TCP 10.137.0.7:48021 > 198.51.100.7:80 flags=A
1797077789.217 vif1360.0 TCP 10.137.0.7:48021 > 198.51.100.7:80 flags=AP
1797077789.218 vif1360.0 TCP 10.137.0.7:48021 > 198.51.100.7:80 flags=A
1797077789.220 vif1360.0 TCP 10.137.0.7:48021 > 198.51.100.7:80 flags=AF
1797077789.224 vif1360.0 UDP 10.137.0.7:5414 > 198.51.100.7:9999 payload=b'C-echo'
1797077789.224 vif1360.0 TCP 10.137.0.7:56005 > 198.51.100.7:80 flags=S
1797077789.225 vif1360.0 TCP 10.137.0.7:56005 > 198.51.100.7:80 flags=A
1797077789.226 vif1360.0 TCP 10.137.0.7:56005 > 198.51.100.7:80 flags=AF
1797077789.226 vif1360.0 TCP 10.137.0.7:56005 > 198.51.100.7:80 flags=A
```

Full file (firewall console included): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-241rc-boot3/run.txt

```text
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mf241-net:
  vif1360.0 TCP 10.137.0.7:27214 > 198.51.100.7:80 flags=S
  vif1360.0 TCP 10.137.0.7:27214 > 198.51.100.7:80 flags=A
  vif1360.0 TCP 10.137.0.7:27214 > 198.51.100.7:80 flags=AP
  vif1360.0 TCP 10.137.0.7:27214 > 198.51.100.7:80 flags=A
  vif1360.0 TCP 10.137.0.7:27214 > 198.51.100.7:80 flags=AF
  vif1360.0 UDP 10.137.0.7:10935 > 10.139.1.1:53 payload=b'\xe0\xd6\x01\x00\x00\x01\x00\x00\x00\x00\x0
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-mf241-net:
  vif1360.0 UDP 10.137.0.7:14883 > 198.51.100.7:9999 payload=b'R-echo'
  vif1360.0 TCP 10.137.0.7:16409 > 198.51.100.7:80 flags=S
  vif1360.0 TCP 10.137.0.7:16409 > 198.51.100.7:80 flags=A
  vif1360.0 TCP 10.137.0.7:16409 > 198.51.100.7:80 flags=AP
  vif1360.0 TCP 10.137.0.7:16409 > 198.51.100.7:80 flags=A
  vif1360.0 TCP 10.137.0.7:16409 > 198.51.100.7:80 flags=AF
  vif1360.0 UDP 10.137.0.7:10085 > 10.139.1.1:53 payload=b'\xf0\xe1\x01\x00\x00\x01\x00\x00\x00\x00\x0
--- firewall console lines about rule changes
[2026-12-12 12:16:36] 2026-12-12T12:16:36-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-12 12:16:36] 
[2026-12-12 12:16:36] 2026-12-12T12:16:36-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.11/"
[2026-12-12 12:16:36] 2026-12-12T12:16:36-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
--
[2026-12-12 12:16:36] 2026-12-12T12:16:36-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-12 12:16:36] 0 udp  any [9999 - 9999]  drop
2026-12-12T12:16:37-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.11/"
[2026-12-12 12:16:37] 2026-12-12T12:16:37-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.11/policy" = "drop"
--
[2026-12-12 12:16:37] 2026-12-12T12:16:37-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-12 12:16:37] 0 udp  any [9999 - 9999]  drop
[2026-12-12 12:16:37] 1   any   accept
2026-12-12T12:16:49-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.11/"
--
[2026-12-12 12:16:49] 2026-12-12T12:16:49-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.11
[2026-12-12 12:16:49] 0   any   accept
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/out/D-241rc-boot3/reload.txt

</details>

<details><summary>Harness code, build and versions</summary>

Harness: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bea138b6b681f3af254119878bca2257c818e4a8/proofs/mirage__qubes-mirage-firewall__241-randomconv/raw/bias.ml (randomconv 0.2.0 as vendored by the build, a fixed-seed byte generator standing in for `Mirage_crypto_rng.generate`).

```text
## build of 48746c8 tree (my_nat.ml diff sha matches the commit), project Dockerfile image
#!/bin/bash
# Reproducible build with the project Dockerfile image (same image as the earlier #241 E2E, Q-mirage/build.sh).
L=<lane>
T=$L/$1
echo "start $(date -u +%FT%TZ) image $(podman image inspect --format "{{.Id}}" localhost/verify-fable-e3-mirage-builder)"
timeout 5400 podman run --rm -i --name "mf241-$1" -v "$T":/tmp/orb-build localhost/verify-fable-e3-mirage-builder
echo "build rc=$?"
cd "$T" && sha256sum dist/qubes-firewall.xen
echo "end $(date -u +%FT%TZ)"
### build-new
start 2026-12-12T12:06:06Z image e0e437f1ab4a6c9e3a3f1095f8d5951c5fb50e1d1a6bb55fab039b754b651cf0
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  qubes-firewall.xen
build rc=0
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  dist/qubes-firewall.xen
end 2026-12-12T12:13:04Z
### build-new2
start 2026-12-12T12:14:46Z image e0e437f1ab4a6c9e3a3f1095f8d5951c5fb50e1d1a6bb55fab039b754b651cf0
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  qubes-firewall.xen
build rc=0
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  dist/qubes-firewall.xen
end 2026-12-12T12:23:25Z
### stock kernel (earlier record, Q-mirage/build-stock)
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  build-stock/dist/qubes-firewall.xen
```

```text
## versions (bare-metal host dom0, 2026-12-12T12:17:38Z)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
kernel-qubes-vm-6.18.51-1.qubes.fc41.x86_64
kernel-qubes-vm-6.18.64-1.qubes.fc41.x86_64
6.18.64-1.qubes.fc41.x86_64
KSM run=0 (0 = off)
--- e2e-mf241-fw prefs/features
kernel                -  e2e-mf241-new
kernelopts            -  
memory                -  64
netvm                 -  e2e-mf241-net
provides_network      -  True
vcpus                 -  1
virt_mode             -  pvh
servicevm              1
qubes-firewall         1
no-default-kernelopts  1
skip-update            1
--- template of client and netvm: fedora-44-xfce
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4  /var/lib/qubes/vm-kernels/e2e-mf241-new/vmlinuz
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-mf241-stock/vmlinuz
```

</details>

Written with AI assistance.
