# mirage/qubes-mirage-firewall#244 (fixes points 1 and 2 of #239): end-to-end result

palainp asked on #244 to try it against #239. In this test it fixes point 1 (behind an OpenBSD-like netvm, `dsthost=` rules now resolve through it) and point 2 (a `drop dsthost=` rule whose name can't be resolved now drops instead of being skipped). Point 3 (the DNS source-port check) is not part of #244; palainp's question about it is answered in `question-239-point3.md`, with a harness check in `harness/`.

OpenBSD-like topology: the firewall has an empty `netvm` and `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`; the Fedora qube at 10.137.0.11, whose netvm is the firewall, stands in for the OpenBSD HVM and serves DNS on 10.139.1.1 (`evil.example` -> 198.51.100.66, `good.example` -> 198.51.100.7). Normal topology: client -> firewall -> netvm. "Left the firewall" is what the gateway or netvm captured from the firewall's address.

| Topology and client rules | Probe | main `80bdb884` | #244 `60482a73` | base `1c582c82` (#244 reverted) |
|---|---|---|---|---|
| OpenBSD-like, `drop dsthost=evil.example`, `accept` | TCP to 198.51.100.66:80 | SYNs left the firewall: `No uplink interface`, `Ignoring rule 0 evil.example drop, could not resolve` | dropped; the firewall resolved `evil.example` through the gateway | SYNs left the firewall (same log as main) |
| same | HTTP and UDP echo to 198.51.100.7 | work | work | work |
| OpenBSD-like, `accept dsthost=good.example`, `drop` | HTTP and UDP echo to 198.51.100.7 | dropped: `Ignoring rule 0 good.example accept, could not resolve` | work; the firewall resolved `good.example` through the gateway | dropped (same log as main) |
| normal, DNS not answering, `drop dsthost=evil.example`, `accept` | TCP to 198.51.100.66:80 | SYNs left the firewall after each 5 s lookup timeout: `Ignoring rule 0 evil.example drop, could not resolve` | dropped: `Could not resolve 0 evil.example drop, dropping the packet` | SYNs left the firewall |
| same | HTTP and UDP echo to 198.51.100.7 | each new packet waited for a 5 s lookup; the HTTP SYN left the firewall but curl's 10 s limit expired | dropped (the rule has no `proto=`, so while the name doesn't resolve it matches everything) | as main |
| OpenBSD-like, DNS not answering, same rules | TCP to 198.51.100.66:80 | SYNs left the firewall (`No uplink interface`) | dropped | not run |

Raw: `out/F-B-dnsup-*`, `out/F-E-dnsup-*`, `out/B-dnsdown-*`, `out/F-B-dnsdown-*`.

## NXDOMAIN and names without an A record

The test resolver answers `nx.example` with NXDOMAIN and `nodata.example` with NOERROR and no A record, both with an SOA record in the authority section as real resolvers send. `nxnosoa.example` gets NXDOMAIN without an SOA.

| Topology and client rules | Probe | main | #244 |
|---|---|---|---|
| normal, `drop dsthost=nx.example`, `drop dsthost=nodata.example`, `accept` | HTTP and UDP echo to 198.51.100.7 | work; both rules skipped with `Ignoring rule ... could not resolve` | work; both rules ignored without a warning |
| OpenBSD-like, same rules | same | work (`No uplink interface`, rules skipped) | work; the firewall asked the gateway and ignored both rules |
| normal, `drop dsthost=nxnosoa.example`, `accept` | same | work (rule skipped) | dropped: `Could not resolve 0 nxnosoa.example drop, dropping the packet` |

ocaml-dns only returns `` `No_domain `` or `` `No_data `` when the negative answer carries an SOA (`find_soa` in `dns_client.ml`); without one it returns `` `Msg "invalid reply, no SOA in nodomain" ``, which #244 handles like a failed lookup.

Raw: `out/N-nxnodata-{main,pr244,comb}/`, `out/F-N-nxnodata-{main,pr244}/`, `out/N2-nosoa-{main,pr244}/`.


## Must keep working (#244 changes how the firewall sends its DNS queries, where their replies are picked up, and the error handling for unresolved rules)

| Behaviour | Case | main | #244 |
|---|---|---|---|
| normal topology, default rules: DNS over UDP and TCP, HTTP, UDP echo, TCP connect, ping | `C-normal-*` | all work | all work |
| normal topology, rule change while the firewall runs | `C-normal-*/reload.txt` | works | works |
| normal topology, `drop dsthost=evil.example` / `accept dsthost=good.example` with DNS answering (the firewall's own lookups through the normal uplink) | `B-dnsup-*`, `E-dnsup-*` | evil dropped, good allowed | evil dropped, good allowed |
| an unresolved `accept dsthost=` rule is still skipped (so its traffic is dropped by the final `drop`) | `E-dnsdown-*` | `Ignoring rule 0 good.example accept, could not resolve`, dropped | same |
| OpenBSD-like topology, default rules: the client's DNS over UDP and TCP, HTTP, UDP echo, TCP connect and ping through the gateway | `F-C-normal-*` | all work | all work |
| OpenBSD-like topology, rule change while the firewall runs | `F-C-normal-pr244/reload.txt` | not run | works |

Both PRs merged onto current main: see the README section "Both PRs together on current main".
