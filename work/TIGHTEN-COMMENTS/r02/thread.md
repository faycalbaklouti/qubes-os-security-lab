# Thread https://github.com/mirage/qubes-mirage-firewall/pull/244 as read on 2026-12-14T15:51Z (GitHub API)

Pull request "Fix openbsd netvm" by palainp, open, created 2026-12-13T13:13:18Z, last update 2026-12-13T16:55:37Z. Labels: none.

## Opening text by palainp

This proposed PR aims to fix issue #239; the fix to the second point was proposed in PR #242. When a DNS query errors, either the domain does not exist and the rule is ignored, or the query fails and the decision (Reject/Accept) determines whether the rule applies (if a user wishes to block a specific domain and the attacker manages to prevent the domain from being resolved, it would be preferable to reject the packet "as a precaution").

The first point has also been addressed: when OpenBSD is used, the current DNS resolution code path was not being utilised (it was only present in the uplink/netvm part of the code, and OpenBSD is a "special" client). I have therefore added `uplink_iface` to locate the "uplink interface" in both cases, which also required retrieving the DNS responses within the dispatcher.

Regarding the last point of #239, I understand the issue, but it will take me a bit more time to fix. It seems the issue would be that a client may not received a dns reply (and another will), so it can disclose a dns request from a client to another with a very low probability. Right?

@faycalbaklouti, would you mind to try out the fixes againts #239?


## comment 7676366459 by faycalbaklouti (ours), 2026-12-13T16:55:37Z

#244 fixes points 1 and 2 of #239 in my test. Behind an OpenBSD-like netvm, `dsthost=` rules now resolve through it, and a `drop dsthost=` rule whose name can't be resolved now drops the packet instead of being skipped.

For point 1 I used the README setup: the firewall has an empty `netvm` and `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`, and a Fedora qube at 10.137.0.11, whose netvm is the firewall, stands in for the OpenBSD HVM. It answers DNS on 10.139.1.1 (`evil.example` is 198.51.100.66, `good.example` is 198.51.100.7) and records every frame the firewall sends it. Point 2 used a normal netvm whose DNS stops answering. Both builds, current main (`80bdb884`) and this branch (`60482a73`), ran on bare-metal Qubes OS 4.3.2 (Xen 4.19.6).

| Setup and client rules | Probe | main | #244 |
|---|---|---|---|
| OpenBSD-like netvm, `drop dsthost=evil.example`, `accept` | TCP to evil.example | **forwarded** (`No uplink interface`, rule skipped) | dropped |
| OpenBSD-like netvm, `accept dsthost=good.example`, `drop` | HTTP and UDP to good.example | dropped (rule skipped) | work |
| normal netvm, DNS not answering, `drop dsthost=evil.example`, `accept` | TCP to evil.example | **forwarded** after each 5 s lookup timeout | dropped |
| same, OpenBSD-like netvm | TCP to evil.example | **forwarded** | dropped |

```text
# main, OpenBSD-like netvm: the rule is skipped and the SYN to evil.example leaves the firewall
[ERROR] [dispatcher] No uplink interface
[WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
1797178587.579 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
# #244: the gateway's resolver log shows the firewall's own lookup, and no SYN to 198.51.100.66 leaves
1797178634.401 dns-udp from 10.137.0.10:25781 name=evil.example -> 198.51.100.66
```

With DNS not answering, #244 also drops the qube's other traffic while the name is unresolved, because the rule has no `proto=` (the "as a precaution" case you described). An unresolved `accept dsthost=` rule is still skipped.

With NXDOMAIN or a name without an A record, the rule is ignored and traffic passes. That relies on the SOA record resolvers put in those answers: for an NXDOMAIN without one, ocaml-dns returns `` `Msg ``, so #244 treats the name as unresolved and the drop rule drops everything (case `N2-nosoa-pr244` in the record).

Default rules gave the same results as main in both setups, including the client's own DNS, HTTP, UDP and ping through the OpenBSD-like gateway. With the normal netvm, `dsthost=` rules with DNS answering and a rule change with `qvm-firewall` while the firewall runs also matched main. The rule change worked behind the OpenBSD-like gateway too (I didn't run that one on main). A local merge of main, #243 and #244 (only `qubes-firewall.sha256` conflicts) gave the same results as #244.

On your question about the last point of #239: close, but the leak goes the other way. A DNS reply can't reach a different client; what can reach a client is a reply to the firewall's own lookup.

`My_nat.free_udp_port` asks `Nat.is_port_free` about `our_ip:port -> resolver:53`, but mirage-nat stores a client's flow under the reply tuple `resolver:53 -> our_ip:port`. So the check passes even when a client's DNS flow to the same resolver already uses that port.

While the firewall's lookup runs, `uplink_listen` (and the new branch in `client_handle_ipv4` here) hands every reply on that port to the resolver, and `My_dns.read` drops the client's reply because its DNS ID matches no pending query. That client just sees a timeout. When the lookup ends (answer, or the 5 s timeout), the port is released. A reply to the firewall's query that arrives later goes through NAT to the client holding the port, which then sees a `dsthost=` name, possibly from another qube's rules, and its address. A reply can't move from one client to another, because mirage-nat refuses a second flow with the same reply tuple.

So "very low probability" fits. Only client UDP flows to the same resolver on port 53 can collide, the UDP table holds at most 625 entries with the default `--nat-table-size`, and the leak also needs a reply that comes after the 5 s timeout. I checked the port check, the late-reply path and the refusal against the real mirage-nat 3.1.0 from this build (output below). I didn't try the collision live, since that needs a client holding hundreds of DNS flows and a resolver that answers late.

[[FOLD: mirage-nat 3.1.0 check (harness built with this project's Dockerfile image, not a live run) | 728 chars, 13 lines]]

The image I built from the head with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR (`25498b1b...`).

Full traces of the runs above (verbatim; only lab host names removed):

[[FOLD: #239 point 1, OpenBSD-like netvm: <code>drop dsthost=evil.example</code>, <code>accept</code>, then <code>accept dsthost=good.example</code>, <code>drop</code>; main, then #244 | 23492 chars, 247 lines]]

[[FOLD: #239 point 2, normal netvm with DNS not answering: <code>drop dsthost=evil.example</code>, <code>accept</code>; main, then #244 | 9905 chars, 107 lines]]

[[FOLD: Regression on #244: default rules and a live rule change, normal netvm and OpenBSD-like netvm | 15830 chars, 220 lines]]

Full record with commands, versions, raw logs and packet captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md

Written with AI assistance.

