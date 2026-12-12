# End-to-end proof for palainp/qubes-mirage-dnshole#13

This folder shows that PR #13 closes two blocklist bypasses in `qubes-mirage-dnshole` without breaking normal use. On `main`, a client can get a blocked name resolved by reusing a UDP source port, and the unikernel accepts packets with a spoofed client source IP. On the PR head, the second query is sinkholed and spoofed packets are dropped at VIF ingress. Allowed DNS, blocked DNS, ICMP and HTTP work the same on both builds.

## Builds tested

| Build | Commit | `dist/qubes-dnshole.xen` sha256 |
|---|---|---|
| `main` (before) | `2ea93b74cb2dd6fb74af8bd25fe31c52959c3883` | `59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92` |
| PR head (after) | `7781c7e8106cf4845273c6a223ef83af19231aa3` | `16df72c6bb0c674b55ec485c39e3b54182a4deedaa0790866d3d8d342b87c206` |

Both hashes match the `qubes-dnshole.sha256` file in their commit. The PR head was built reproducibly with the project's `Dockerfile` image and passes `ocamlformat 0.27.0 --check`.

Commit `7781c7e8` covers both review requests from `@palainp` (2026-12-12T10:05:33Z). It restores the `(* TODO: do something when Memory_critical is returned *)` comment. It also inspects or drops every UDP and TCP packet sent to the resolver IPs (`dns0`/`dns1`) on any port. Only ICMP to the resolver IPs is still forwarded through NAT, as on `main`.

## Environment

Bare-metal Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off (`ksm/run=0`). The shared host had `qubes-core-dom0 4.4.1-1.l1pr1006.fc41` installed for an unrelated test at the time. That package doesn't take part in packet handling inside a PVH unikernel.

All three qubes were throwaway and were removed afterwards.

| Qube | Role |
|---|---|
| `e2e-l6-dcli` | Fedora 44 client AppVM, `10.137.0.64` |
| `e2e-l6-dns` | `qubes-mirage-dnshole` PVH StandaloneVM, 128 MB RAM |
| `e2e-l6-dnet` | Fedora 44 upstream NetVM with DNS on `10.139.1.1:53` and `:5353`, HTTP on `93.184.215.14:80` |

The upstream DNS server answers `example.com` with `93.184.215.14` and `tracker.example.com` with `198.51.100.99`. The blocklist tarball `tracking.tar` holds `0.0.0.0 blocked.example.test` and `0.0.0.0 tracker.example.com` and was imported into `:root`.

The unikernel sends uplink frames to `~dst:(Eth.mac uplink)` (`00:16:3e:5e:6c:00`). A Linux `xen-netback` vif drops those frames, so `e2e-l6-dnet` has a `netdev ingress` nft rule that rewrites the destination to `fe:ff:ff:ff:ff:ff` (`PACKET_HOST`). This only makes the test NetVM accept the traffic. It is the same on both builds.

## Results

| Test | `main` | PR head |
|---|---|---|
| Query 1, allowed `example.com` from UDP port `53111` | `93.184.215.14` | `93.184.215.14` |
| Query 2, blocked `tracker.example.com` from the same socket | `198.51.100.99` (bypass via cached NAT entry) | `127.0.0.1` (sinkholed) |
| Spoofed source `10.137.0.250` sent from `10.137.0.64` | Processed (`10.137.0.250 does not exist as a client` on reply) | Dropped at VIF ingress |
| UDP DNS for `tracker.example.com` to `10.139.1.1:5353` | `127.0.0.1` (sinkholed) | `127.0.0.1` (sinkholed) |
| Non-DNS UDP payload to `10.139.1.1:5353` | Dropped | Dropped |
| TCP to `10.139.1.1:53` and `:5353` | Dropped (SYN has no DNS payload) | Dropped |
| Allowed DNS `example.com` | `93.184.215.14` | `93.184.215.14` |
| Blocked DNS `blocked.example.test` | `127.0.0.1` | `127.0.0.1` |
| Ping `10.139.1.1` | `rc=0` | `rc=0` |
| Ping `93.184.215.14` | `rc=0` | `rc=0` |
| HTTP GET `93.184.215.14:80` | `DNSHOLE_WEB_OK!` | `DNSHOLE_WEB_OK!` |

Key unikernel log lines from the PR head:

```
[WARNING] [unikernel] Dropping spoofed IPv4 packet from dom1452:10.137.0.64[00:16:3e:5e:6c:00] (src=10.137.0.250, dst=10.139.1.1)
Dropping TCP packet to DNS resolver from 10.137.0.64 to enforce DNS inspection
```

## Not covered

The packet captures `uplink.pcap` and `client.pcap` hold only the initial ARP frames. The 28-second `sniff_pcap.py` window ended while the client was still booting, before `dnshole_e2e.py probe` ran. The probe replies and the unikernel console logs record each packet decision, so the results above come from those.

`--pass=true`, `--subdomains=true` and delivery of the `qubes.Notifications` popup were not tested.
