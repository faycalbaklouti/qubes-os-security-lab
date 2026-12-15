`my_nat.ml` picks NAT and internal DNS source ports with `Stdlib.Random.int`. Nothing seeds `Stdlib.Random` in the unikernel, so the ports follow the same sequence after every boot.

This switches to `Mirage_crypto_rng.generate`, which `my_dns.ml` already uses. The generated `mirage/main.ml` initializes that RNG before `Unikernel.start`, so it is ready before the first port is picked.

Fixes #240

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with a throwaway client, the Mirage firewall and a netvm, capturing in the netvm. The kernel is this branch built with the project's Dockerfile (`74e92df2...`, same as the committed hash).

| Kernel | Boot | NAT source ports of the first five connections |
|---|---|---|
| `main` | 1 | 25781 14816 54262 37580 30132 |
| `main` | 2 | 25781 14816 54262 37580 30132 |
| this PR | 1 | 7868 8273 52855 12459 45109 |
| this PR | 2 | 61640 3184 21838 14094 63183 |

DNS over UDP and TCP, HTTP, UDP echo and a TCP connect all work on both boots, and a rule change with `qvm-firewall` takes effect while running. `ocamlformat --check` (0.27.0) is clean. Not tested with a real uplink. Full record with commands, versions and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/925d9465b0c9d957f58605db1e9d6b8e9736d833/proofs/mirage__qubes-mirage-firewall__241-242/241/README.md

#242 also changes `qubes-firewall.sha256`, so whichever PR is merged second needs that hash regenerated. I'll rebase and rebuild this one if #242 goes in first.

Full traces of the runs above (verbatim; only lab host names removed):

The NAT source ports in the table are the first five ports in each capture below. Firewall console output and packet captures are in the linked files.

<details><summary><code>main</code>: boot 1, then boot 2 (same source ports)</summary>

```text
### pass D-stock-boot1  kernel=e2e-q-stock  dns-silent=0  2026-12-12T08:58:30Z
--- client firewall (qvm-firewall e2e-q-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 540, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-q-stock/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-q-stock/vmlinuz
--- probes from e2e-q-client (10.137.0.5)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.4) seen in e2e-q-net
1797065930.004 vif540.0 UDP 10.137.0.4:25781 > 10.139.1.1:53 payload=b'\xd8B\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797065930.005 vif540.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=S
1797065930.005 vif540.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=A
1797065930.005 vif540.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=AP
1797065930.005 vif540.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=A
1797065930.005 vif540.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=AF
1797065930.024 vif540.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=S
1797065930.024 vif540.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=A
1797065930.024 vif540.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=AP
1797065930.025 vif540.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=A
1797065930.026 vif540.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=AF
1797065930.028 vif540.0 UDP 10.137.0.4:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797065930.029 vif540.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=S
1797065930.029 vif540.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=A
1797065930.029 vif540.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=AF
1797065930.029 vif540.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=A
```

Full file (the firewall console lines after `--- firewall console` are in the full file): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/mirage__qubes-mirage-firewall__241-242/raw/out/D-stock-boot1/run.txt

```text
### pass D-stock-boot2  kernel=e2e-q-stock  dns-silent=0  2026-12-12T08:58:56Z
--- client firewall (qvm-firewall e2e-q-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 542, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-q-stock/vmlinuz",
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-q-stock/vmlinuz
--- probes from e2e-q-client (10.137.0.5)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.4) seen in e2e-q-net
1797065956.326 vif542.0 UDP 10.137.0.4:25781 > 10.139.1.1:53 payload=b'\xbf\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797065956.327 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=S
1797065956.327 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=R
1797065956.330 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=S
1797065956.330 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=A
1797065956.330 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=AP
1797065956.330 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=A
1797065956.330 vif542.0 TCP 10.137.0.4:14816 > 10.139.1.1:53 flags=AF
1797065956.347 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=S
1797065956.347 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=R
1797065956.350 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=S
1797065956.350 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=A
1797065956.350 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=AP
1797065956.350 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=A
1797065956.351 vif542.0 TCP 10.137.0.4:54262 > 198.51.100.7:80 flags=AF
1797065956.352 vif542.0 UDP 10.137.0.4:37580 > 198.51.100.7:9999 payload=b'C-echo'
1797065956.352 vif542.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=S
1797065956.352 vif542.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=A
1797065956.352 vif542.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=AF
1797065956.352 vif542.0 TCP 10.137.0.4:30132 > 198.51.100.7:80 flags=A
```

Full file (the firewall console lines after `--- firewall console` are in the full file): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/mirage__qubes-mirage-firewall__241-242/raw/out/D-stock-boot2/run.txt

</details>

<details><summary>This PR: boot 1, boot 2, then a live rule change with <code>qvm-firewall</code></summary>

```text
### pass D-241-boot1  kernel=e2e-q-241  dns-silent=0  2026-12-12T08:56:54Z
--- client firewall (qvm-firewall e2e-q-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 536, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-q-241/vmlinuz",
74e92df2ab94183c968e128ba751e4fa78674ebca5df77d944252100edf250f9  /var/lib/qubes/vm-kernels/e2e-q-241/vmlinuz
--- probes from e2e-q-client (10.137.0.5)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.4) seen in e2e-q-net
1797065834.553 vif536.0 UDP 10.137.0.4:7868 > 10.139.1.1:53 payload=b'\xa4\x8b\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797065834.554 vif536.0 TCP 10.137.0.4:8273 > 10.139.1.1:53 flags=S
1797065834.554 vif536.0 TCP 10.137.0.4:8273 > 10.139.1.1:53 flags=A
1797065834.554 vif536.0 TCP 10.137.0.4:8273 > 10.139.1.1:53 flags=AP
1797065834.554 vif536.0 TCP 10.137.0.4:8273 > 10.139.1.1:53 flags=A
1797065834.555 vif536.0 TCP 10.137.0.4:8273 > 10.139.1.1:53 flags=AF
1797065834.572 vif536.0 TCP 10.137.0.4:52855 > 198.51.100.7:80 flags=S
1797065834.573 vif536.0 TCP 10.137.0.4:52855 > 198.51.100.7:80 flags=A
1797065834.573 vif536.0 TCP 10.137.0.4:52855 > 198.51.100.7:80 flags=AP
1797065834.573 vif536.0 TCP 10.137.0.4:52855 > 198.51.100.7:80 flags=A
1797065834.574 vif536.0 TCP 10.137.0.4:52855 > 198.51.100.7:80 flags=AF
1797065834.575 vif536.0 UDP 10.137.0.4:12459 > 198.51.100.7:9999 payload=b'C-echo'
1797065834.576 vif536.0 TCP 10.137.0.4:45109 > 198.51.100.7:80 flags=S
1797065834.576 vif536.0 TCP 10.137.0.4:45109 > 198.51.100.7:80 flags=A
1797065834.576 vif536.0 TCP 10.137.0.4:45109 > 198.51.100.7:80 flags=AF
1797065834.576 vif536.0 TCP 10.137.0.4:45109 > 198.51.100.7:80 flags=A
```

Full file (the firewall console lines after `--- firewall console` are in the full file): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/mirage__qubes-mirage-firewall__241-242/raw/out/D-241-boot1/run.txt

```text
### pass D-241-boot2  kernel=e2e-q-241  dns-silent=0  2026-12-12T08:57:41Z
--- client firewall (qvm-firewall e2e-q-client list)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
--- firewall domain: domid 538, kernel loaded by Xen:
                "kernel": "/var/lib/qubes/vm-kernels/e2e-q-241/vmlinuz",
74e92df2ab94183c968e128ba751e4fa78674ebca5df77d944252100edf250f9  /var/lib/qubes/vm-kernels/e2e-q-241/vmlinuz
--- probes from e2e-q-client (10.137.0.5)
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
dnstcp:10.139.1.1:example.com            -> reply 198.51.100.7
http:198.51.100.7                        -> hello from the test netvm
udp:198.51.100.7:9999:C-echo             -> reply b'echo:C-echo'
tcp:198.51.100.7:80                      -> connected
--- waiting for capture to end
--- packets from the firewall (10.137.0.4) seen in e2e-q-net
1797065881.404 vif538.0 UDP 10.137.0.4:61640 > 10.139.1.1:53 payload=b'06\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01'
1797065881.404 vif538.0 TCP 10.137.0.4:3184 > 10.139.1.1:53 flags=S
1797065881.404 vif538.0 TCP 10.137.0.4:3184 > 10.139.1.1:53 flags=A
1797065881.404 vif538.0 TCP 10.137.0.4:3184 > 10.139.1.1:53 flags=AP
1797065881.405 vif538.0 TCP 10.137.0.4:3184 > 10.139.1.1:53 flags=A
1797065881.405 vif538.0 TCP 10.137.0.4:3184 > 10.139.1.1:53 flags=AF
1797065881.422 vif538.0 TCP 10.137.0.4:21838 > 198.51.100.7:80 flags=S
1797065881.422 vif538.0 TCP 10.137.0.4:21838 > 198.51.100.7:80 flags=A
1797065881.422 vif538.0 TCP 10.137.0.4:21838 > 198.51.100.7:80 flags=AP
1797065881.423 vif538.0 TCP 10.137.0.4:21838 > 198.51.100.7:80 flags=A
1797065881.424 vif538.0 TCP 10.137.0.4:21838 > 198.51.100.7:80 flags=AF
1797065881.425 vif538.0 UDP 10.137.0.4:14094 > 198.51.100.7:9999 payload=b'C-echo'
1797065881.426 vif538.0 TCP 10.137.0.4:63183 > 198.51.100.7:80 flags=S
1797065881.426 vif538.0 TCP 10.137.0.4:63183 > 198.51.100.7:80 flags=A
1797065881.426 vif538.0 TCP 10.137.0.4:63183 > 198.51.100.7:80 flags=AF
1797065881.427 vif538.0 TCP 10.137.0.4:63183 > 198.51.100.7:80 flags=A
```

Full file (the firewall console lines after `--- firewall console` are in the full file): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/mirage__qubes-mirage-firewall__241-242/raw/out/D-241-boot2/run.txt

```text
--- rules changed while running: drop udp/9999, accept rest
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     udp       9999     -               -          -       -
1   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> no reply (TimeoutError)
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-q-net:
  vif538.0 TCP 10.137.0.4:37661 > 198.51.100.7:80 flags=S
  vif538.0 TCP 10.137.0.4:37661 > 198.51.100.7:80 flags=A
  vif538.0 TCP 10.137.0.4:37661 > 198.51.100.7:80 flags=AP
  vif538.0 TCP 10.137.0.4:37661 > 198.51.100.7:80 flags=A
  vif538.0 TCP 10.137.0.4:37661 > 198.51.100.7:80 flags=AF
  vif538.0 UDP 10.137.0.4:23298 > 10.139.1.1:53 payload=b'\\\xbf\x01\x00\x00\x01\x00\x00\x00\x00\x00\x
--- rules reset to accept all
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
udp:198.51.100.7:9999:R-echo             -> reply b'echo:R-echo'
http:198.51.100.7                        -> hello from the test netvm
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
  packets from the firewall seen in e2e-q-net:
  vif538.0 UDP 10.137.0.4:47267 > 198.51.100.7:9999 payload=b'R-echo'
  vif538.0 TCP 10.137.0.4:63212 > 198.51.100.7:80 flags=S
  vif538.0 TCP 10.137.0.4:63212 > 198.51.100.7:80 flags=A
  vif538.0 TCP 10.137.0.4:63212 > 198.51.100.7:80 flags=AP
  vif538.0 TCP 10.137.0.4:63212 > 198.51.100.7:80 flags=A
  vif538.0 TCP 10.137.0.4:63212 > 198.51.100.7:80 flags=AF
  vif538.0 UDP 10.137.0.4:58118 > 10.139.1.1:53 payload=b'\xb3(\x01\x00\x00\x01\x00\x00\x00\x00\x00\x0
--- firewall console lines about rule changes
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.5
[2026-12-12 08:58:08] 
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.5/"
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.5/policy" = "drop"
--
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.5
[2026-12-12 08:58:08] 0 udp  any [9999 - 9999]  drop
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.5/"
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [qubes.db] got update: "/qubes-firewall/10.137.0.5/policy" = "drop"
--
[2026-12-12 08:58:08] 2026-12-12T08:58:08-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.5
[2026-12-12 08:58:08] 0 udp  any [9999 - 9999]  drop
[2026-12-12 08:58:08] 1   any   accept
[2026-12-12 08:58:20] 2026-12-12T08:58:20-00:00: [INFO] [qubes.db] got rm "/qubes-firewall/10.137.0.5/"
--
[2026-12-12 08:58:20] 2026-12-12T08:58:20-00:00: [INFO] [dispatcher] New firewall rules for 10.137.0.5
[2026-12-12 08:58:20] 0   any   accept
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/mirage__qubes-mirage-firewall__241-242/raw/out/D-241-boot2/reload.txt

</details>

<details><summary>Versions and kernel hashes</summary>

```text
## versions (bare-metal host dom0, 2026-12-12T09:00:44Z)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
6.18.64-1.qubes.fc41.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
6.18.64-1.qubes.fc41.x86_64
kernel                -  e2e-q-242
kernelopts            -  
maxmem                -  64
memory                -  64
netvm                 -  e2e-q-net
provides_network      -  True
vcpus                 -  1
virt_mode             -  pvh
servicevm              1
qubes-firewall         1
no-default-kernelopts  1
74e92df2ab94183c968e128ba751e4fa78674ebca5df77d944252100edf250f9  /var/lib/qubes/vm-kernels/e2e-q-241/vmlinuz
2b0631490d0c2d01e250e92a048f910862ee49682089c73d3c0a4ac2430e663d  /var/lib/qubes/vm-kernels/e2e-q-242/vmlinuz
a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350  /var/lib/qubes/vm-kernels/e2e-q-stock/vmlinuz
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/mirage__qubes-mirage-firewall__241-242/raw/versions.txt

</details>

Written with AI assistance.
