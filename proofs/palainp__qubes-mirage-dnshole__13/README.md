# palainp/qubes-mirage-dnshole#13: end-to-end proof

PR #13 closes a blocklist bypass and adds the missing check on client source addresses. On `main`, a client can get a blocked name resolved by reusing a UDP source port, and the unikernel accepts packets with a spoofed client source IP. On the PR head, the second query is sinkholed and spoofed packets are dropped at VIF ingress. Allowed DNS, blocked DNS, ICMP and HTTP work the same on both builds.

[palainp/qubes-mirage-dnshole#13](https://github.com/palainp/qubes-mirage-dnshole/pull/13) was closed without merging on 13 December 2026, in favour of the maintainer's [palainp/qubes-mirage-dnshole#14](https://github.com/palainp/qubes-mirage-dnshole/pull/14). #14 takes the anti-spoofing commit from #13, without its check on the destination address, and rewrites the DNS-first logic. It was merged on 15 December 2026 and fixed palainp/qubes-mirage-dnshole#12. Its test is on [palainp__qubes-mirage-dnshole__14](../palainp__qubes-mirage-dnshole__14/README.md).

## Results

Query 1 asks for the allowed `example.com` from UDP port `53111` and gets `93.184.215.14` on both builds.

- Query 2 asks for the blocked `tracker.example.com` from the same socket. `main` answers `198.51.100.99` (bypass via cached NAT entry); the PR head answers `127.0.0.1` (sinkholed).
- A query with the spoofed source `10.137.0.250` is sent from `10.137.0.64`. `main` processes it; the PR head drops it at VIF ingress.

Same results on both builds:

| Test | Result |
|---|---|
| UDP DNS for tracker.example.com to 10.139.1.1:5353 | `127.0.0.1` (sinkholed) |
| Non-DNS UDP payload to 10.139.1.1:5353 | Dropped |
| TCP to 10.139.1.1:53 and :5353 | Dropped (on `main` because the SYN has no DNS payload) |
| Allowed DNS example.com | `93.184.215.14` |
| Blocked DNS blocked.example.test | `127.0.0.1` |
| Ping 10.139.1.1 | `rc=0` |
| Ping 93.184.215.14 | `rc=0` |
| HTTP GET 93.184.215.14:80 | page served |

The HTTP response body was `DNSHOLE_WEB_OK!` on both builds.

On `main`, the unikernel logged `10.137.0.250 does not exist as a client` when the replies came back. Key unikernel log lines from the PR head:

```text
[WARNING] [unikernel] Dropping spoofed IPv4 packet from dom1452:10.137.0.64[00:16:3e:5e:6c:00] (src=10.137.0.250, dst=10.139.1.1)
Dropping TCP packet to DNS resolver from 10.137.0.64 to enforce DNS inspection
```

## Builds tested

- `main` (before): `2ea93b74cb2dd6fb74af8bd25fe31c52959c3883`, `dist/qubes-dnshole.xen` sha256 `59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92`.
- PR head (after): `7781c7e8106cf4845273c6a223ef83af19231aa3`, `dist/qubes-dnshole.xen` sha256 `16df72c6bb0c674b55ec485c39e3b54182a4deedaa0790866d3d8d342b87c206`.

Both hashes match the `qubes-dnshole.sha256` file in their commit. The PR head was built reproducibly with the project's `Dockerfile` image and passes `ocamlformat 0.27.0 --check`.

Commit `7781c7e8` covers both review requests from `@palainp` (2026-12-12T10:05:33Z). It restores the `(* TODO: do something when Memory_critical is returned *)` comment. It also inspects or drops every UDP and TCP packet sent to the resolver IPs (`dns0`/`dns1`) on any port. Only ICMP to the resolver IPs is still forwarded through NAT, as on `main`.

## Environment

Bare-metal Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM (Linux memory page merging) was off (`ksm/run=0`). The shared host had `qubes-core-dom0 4.4.1-1.l1pr1006.fc41` installed for an unrelated test at the time. That package doesn't take part in packet handling inside a PVH unikernel.

All three qubes were throwaway and were removed afterwards.

| Qube (name in the logs ends in) | Role |
|---|---|
| `-dcli` | Fedora 44 client AppVM, `10.137.0.64` |
| `-dns` | `qubes-mirage-dnshole` PVH StandaloneVM, 128 MB RAM |
| `-dnet` | Fedora 44 upstream NetVM with DNS on `10.139.1.1:53` and `:5353`, HTTP on `93.184.215.14:80` |

The upstream DNS server answers `example.com` with `93.184.215.14` and `tracker.example.com` with `198.51.100.99`. The blocklist tarball `tracking.tar` holds `0.0.0.0 blocked.example.test` and `0.0.0.0 tracker.example.com` and was imported into `:root`.

The unikernel sends uplink frames to `~dst:(Eth.mac uplink)` (`00:16:3e:5e:6c:00`). A Linux `xen-netback` vif drops those frames, so the test NetVM has a `netdev ingress` nft rule that rewrites the destination to `fe:ff:ff:ff:ff:ff` (`PACKET_HOST`). This only makes the test NetVM accept the traffic, and it is the same on both builds.

## Not covered

The packet captures `uplink.pcap` and `client.pcap` hold only the initial ARP frames. The 28-second `sniff_pcap.py` window ended while the client was still booting, before `dnshole_e2e.py probe` ran. The probe replies and the unikernel console logs record each packet decision, so the results above come from those.

`--pass=true`, `--subdomains=true` and delivery of the `qubes.Notifications` popup were not tested.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
