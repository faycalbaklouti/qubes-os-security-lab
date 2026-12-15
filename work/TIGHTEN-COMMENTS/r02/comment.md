#244 fixes points 1 and 2 of #239 in my test. Behind an OpenBSD-like netvm, the firewall now resolves `dsthost=` names through that netvm. When DNS doesn't answer for the name in a `drop dsthost=` rule, the firewall now drops the packet instead of skipping the rule.

For point 1 I used the setup from this repository's README: the firewall had an empty `netvm` and `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`. A Fedora qube at 10.137.0.11 stood in for the OpenBSD HVM, with the firewall as its netvm. The Fedora qube answered DNS on 10.139.1.1 (`evil.example` was 198.51.100.66, `good.example` 198.51.100.7) and recorded every frame the firewall sent it. For point 2 I made the test DNS server stop answering, with a normal netvm and in the OpenBSD-like setup. I ran main and #244 on bare-metal Qubes OS 4.3.2.

| Setup and client rules | Probe | main `80bdb884` | #244 `60482a73` |
|---|---|---|---|
| OpenBSD-like netvm, `drop dsthost=evil.example`, `accept` | TCP to 198.51.100.66:80 | SYNs left the firewall (`No uplink interface`, rule skipped) | dropped after resolving `evil.example` through the netvm |
| OpenBSD-like netvm, `accept dsthost=good.example`, `drop` | HTTP and UDP echo to 198.51.100.7 | dropped (rule skipped) | allowed |
| DNS not answering, normal or OpenBSD-like netvm, `drop dsthost=evil.example`, `accept` | TCP to 198.51.100.66:80 | SYNs left the firewall (normal netvm: after each 5 s lookup timeout; OpenBSD-like: `No uplink interface`) | dropped |

While DNS doesn't answer, #244 treats an unresolved `drop dsthost=` rule as matching any destination, which is the "as a precaution" behaviour you described. The rule in my test had no `proto=`, so on the normal netvm #244 also dropped HTTP and UDP echo to 198.51.100.7. #244 still skips an unresolved `accept dsthost=` rule, so a trailing `drop` rule blocks what that accept rule would allow.

With a `drop dsthost=` rule for a name that doesn't exist (NXDOMAIN) or has no A record, #244 ignores the rule and traffic passes. This relies on the SOA record that resolvers put in those answers. For an NXDOMAIN without one, ocaml-dns returns `` `Msg ``, so #244 treats the name as unresolved. In my test, the drop rule then blocked HTTP and UDP echo to 198.51.100.7.

With default rules, the client could use DNS, HTTP, UDP and ping on both builds in both setups. With the normal netvm, #244 behaved like main for `dsthost=` rules with DNS answering and for a rule change while the firewall ran. With the OpenBSD-like netvm, the rule change also worked on #244. I didn't run that one on main.

I built the image from `60482a73` with the project's Dockerfile. Its hash matches the `qubes-firewall.sha256` in this PR. On a local merge of main, #243 and #244 (only `qubes-firewall.sha256` conflicts), the #239 cases I reran on it gave the same results as #244. [The results page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md) compares main and #244 case by case, and [the traces](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/traces-244.md) have the console and capture output for the table's cases and for the regression runs on #244. [The setup page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/README.md) describes the setup, the builds and the merge.

On your question about the last point of #239: close, but the leak goes the other way. No client can get the reply to another client's DNS query this way, because mirage-nat refuses to give two flows to the same resolver the same external port. A client can get a late reply to the firewall's own lookup instead.

`My_nat.free_udp_port` checks whether a port is free by looking up the outgoing tuple, from the firewall to the resolver. mirage-nat stores a client's flow under the reply tuple, from the resolver to the firewall. So the check passes even when a client's DNS flow to the same resolver already uses that port.

During its own lookup, the firewall hands every reply on that port to `My_dns.read`, which drops the reply meant for the client because the DNS ID of that reply matches no pending query. That client just sees a timeout. The lookup releases the port when it gets an answer or after the 5 s timeout. If a reply to the firewall's query arrives after that, NAT sends it to the client holding the port. That reply can show the client a `dsthost=` name and, when the name resolves, the address. The name may come from the rules of another client.

So I agree the probability is very low. Only client UDP flows to the same resolver on port 53 can collide. The UDP table holds at most 625 entries with the default `--nat-table-size`, against about 64,500 ports. The leak also needs a reply that arrives after the lookup has released the port. In a harness with mirage-nat 3.1.0, the port check passed for a port that a client flow already held, and NAT translated a reply on that port to that client's address and port. mirage-nat also refused a second flow with the same reply tuple ([notes and harness](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/question-239-point3.md)). The rest comes from reading the code. I didn't try the collision on a live firewall.

<details><summary>mirage-nat 3.1.0 check (a harness built with this project's Dockerfile image, not a live run)</summary>

```text
1. client A 10.137.0.5:40000 -> 10.139.1.1:53, NAT picks external port 50000: Ok
2. is_port_free with the tuple My_nat.free_udp_port passes (src=10.137.0.4 dst=10.139.1.1 50000->53): true
3. is_port_free with the reply tuple the NAT table uses (src=10.139.1.1 dst=10.137.0.4 53->50000): false
4. a reply 10.139.1.1:53 -> 10.137.0.4:50000 that is not taken by the firewall's resolver is translated to 10.137.0.5:40000
5. client B 10.137.0.6:40001 -> 10.139.1.1:53, port generator always returns 50000: Error Overlap
```

</details>

Written with AI assistance (tests, code reading and harness by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2).
