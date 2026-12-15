OpenBSD-like NetVM (--ipv4-gw): dsthost= rules fail to resolve and unresolved drop rules fail open

In the documented OpenBSD-like NetVM topology (`AppVMs -> qubes-mirage-firewall <- OpenBSD` with `--ipv4=X.X.X.X --ipv4-gw=Y.Y.Y.Y`), `dsthost=` (`dnsname`) firewall rules cannot send or receive DNS queries, and unresolved `action=drop dsthost=<domain>` rules return `No_match` and fail open. Separately, `My_nat.free_udp_port` checks the outbound NAT tuple instead of `mirage-nat`'s inbound reply tuple when picking a DNS source port.

### What breaks (`main` at `1c582c82f6da`)

1. `Dispatcher.send_dns_client_query` (`dispatcher.ml:524`) requires `t.uplink = Some uplink`, which is always `None` when the upstream gateway connects as a client VIF via `--ipv4-gw`, and `client_handle_ipv4` (`dispatcher.ml:374`) does not route DNS replies arriving on the gateway client VIF into `dns_responses`.
2. When `dns_client` returns `Error _`, `Rules.Classifier.matches_dest` (`rules.ml:65-69`) logs `"Ignoring rule ..., could not resolve"` and returns `No_match` even when `rule.action = Drop`. A rule list with `action=drop dsthost=blocked.example` ahead of `action=accept` skips the `drop` rule and forwards the packet (both in the OpenBSD flip and during normal DNS timeouts).
3. `My_nat.free_udp_port` (`my_nat.ml:47`) calls `Nat.is_port_free` with `~src:our_ip ~dst ~src_port ~dst_port:53`, whereas `mirage-nat` indexes active client NAT reply entries under the inbound tuple `~src:dst ~dst:our_ip ~src_port:53 ~dst_port:src_port`, allowing `My_dns` to pick a port already used by an active client DNS query and divert its reply.

### Verification & reference patch (CC0-1.0 / public domain)

Tested against the real Mirage firewall OCaml modules (`dune -warn-error +A`) across 17 OpenBSD-flip and DNS failure scenarios (failing before, passing after) and two clean reproducible `.xen` builds (`78935fec9a73d8d1469f29028630ae4c9384579f4e21122c896f5d684dacd45e`); not booted against a live OpenBSD HVM.

- Reference diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/patches/verified/full-tcb-20261210/07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff
- OpenBSD-flip audit notes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/docs/mirage-firewall-openbsd-flip-audit.md

Written with AI assistance.

### faycalbaklouti 2026-12-11T06:59:15Z
Bare-metal follow-up on `Xen 4.19.6-7` and a real OpenBSD 7.6 kernel:

1. Live OpenBSD-flip (`--ipv4=10.137.0.3 --ipv4-gw=10.137.0.4`, `netvm=''`, HVM gateway + Linux stubdomain attached in reverse) with `drop dsthost=blocked.example.org proto=udp` followed by `accept`: unpatched `1c582c8` logged `No uplink interface` / `Ignoring rule 0 ... drop, could not resolve` and forwarded `10` UDP `:9999` packets to the blocked destination; the combined v2 unikernel (`53d154ce89dc...`) logged `dropping as if it matched` and leaked `0` packets. (In that capture, Mirage's DNS query went to `10.139.1.1:53` while the test responder only listened on `10.137.0.4:53`, so unresolved UDP `drop` matched both ports; the DNS-resolution path through the flipped vif itself remains verified by the OCaml harness.)
2. On a booted OpenBSD 7.6 kernel, `pfctl -nvf` and `pfctl -f` loaded the recommended `pf.conf` cleanly (`13` rules, `0` warnings). Live packet tests caught one needed OpenBSD config line: `rdr-to 127.0.0.1` keeps Mirage's source IP, so stock OpenBSD `unbound` returns `REFUSED` unless `/var/unbound/etc/unbound.conf` includes `access-control: <mirage_ip>/32 allow`.

Trace and updated audit doc:
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/68ab4d9/traces/61-baremetal-mirage-v2full-idle-cpu-and-openbsd-flip-239.txt
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/68ab4d9/docs/mirage-firewall-openbsd-flip-audit.md

Written with AI assistance.