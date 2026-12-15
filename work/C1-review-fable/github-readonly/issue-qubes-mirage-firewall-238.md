rules.ml: specialtarget=dns combined with proto=udp/tcp skips DNS IP and port-53 checks (plus inter-client forwarding)

When a Qubes firewall rule combines `specialtarget=dns` with `proto=udp` or `proto=tcp`, `rules.ml` matches all UDP or TCP traffic to any destination IP and port instead of restricting packets to the Qubes DNS resolvers on port 53. Separately, packets sent from one connected client qube addressed to a sibling client qube on the same Mirage firewall are forwarded between those clients rather than dropped.

### Root cause (`main` at `1c582c82f6da`)

1. `specialtarget=dns` + `proto=` (`rules.ml`): In `matches_proto`, the `| Some rule_proto, _ ->` branch checks only the L4 protocol and `dstports` without checking `rule.specialtarget`. When a user adds a hand-typed rule such as `qvm-firewall <vm> add accept specialtarget=dns proto=udp`, packets to arbitrary external UDP destinations and ports match that `accept` rule.
2. Client-to-client forwarding (`packet.ml` / `rules.ml`): Traffic arriving from a client VIF whose destination IP belongs to another client VIF attached to the same Mirage firewall instance is routed across clients rather than dropped (unlike standard Qubes `sys-firewall` `qubes-ipv4.nft`, which blocks inter-qube forwarding by default).

### Workaround

Replace `accept specialtarget=dns proto=udp` (or `proto=tcp`) with `accept specialtarget=dns` (omitting `proto=`), or switch shared client qubes to `sys-firewall` until updated.

### Verification

- Booted `qubes_firewall.xen` as a PVH ProxyVM inside Qubes OS 4.3.2 (Xen 4.19.6) between `sys-net` and a client qube configured with `accept specialtarget=dns proto=udp` + `drop`: `tcpdump` on the uplink VIF in `sys-net` captured 5 of 5 non-DNS UDP packets (`198.51.100.99:9999`) forwarded on unpatched `1c582c82f6da` and 0 of 5 on the patched unikernel, while DNS queries to `10.139.1.1:53` succeeded (3 of 3) on both ([console and tcpdump log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt)).
- Also verified across 21 OCaml `dune` scenarios and two reproducible Xen unikernel builds.

### Reference patch (CC0-1.0 / public domain)

- Patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/patches/verified/expansion/e3-contrib-mirage/qubes-mirage-firewall.patch
- Full write-up: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md

Written with AI assistance.

### faycalbaklouti 2026-12-11T06:59:15Z
Quick bare-metal follow-up on `Xen 4.19.6-7` (quiet host, load `0.01`-`0.19`) using the combined unikernel built with both this patch and the `shared-memory-ring` bounds patch (`53d154ce89dc...`):

1. Clean interleaved A-B-A-B idle-CPU measurement (`60 s` per round, downstream client paused with `xl pause`): both unpatched `1c582c8` (`0.000 s`, `0.000 s`) and the patched unikernel (`0.000 s`, `0.000 s`) used `0.00%` of 1 vCPU. There is no idle-CPU regression.
2. Live `accept specialtarget=dns proto=udp` + `drop` packet check on bare-metal Xen 4.19.6: `3` DNS queries forwarded to `10.139.1.1:53`, `0` non-DNS UDP `:9999` packets leaked.

Verbatim trace: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/68ab4d9/traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt

Written with AI assistance.