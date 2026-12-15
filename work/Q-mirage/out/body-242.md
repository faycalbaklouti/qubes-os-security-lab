Two bugs in `rules.ml` let a qube send traffic that its Qubes firewall rules should block.

A rule like `accept specialtarget=dns proto=udp` accepts UDP to any address and port. Once `proto=` is set, `matches_proto` never looks at `specialtarget`. The first commit applies the same limits as `specialtarget=dns` without `proto=`: one of the DNS servers, port 53. Fixes #238.

If the name in a `dsthost=` rule can't be resolved, the rule is skipped whatever its action. So with `drop dsthost=example.com` followed by `accept`, a DNS failure lets traffic to example.com through. After the second commit an unresolved drop rule drops the packet, and an unresolved accept rule is still skipped. This means that while the name can't be resolved, everything the drop rule could match is dropped, so a rule without `proto=` blocks the qube's traffic until DNS answers again. The Linux firewall in Qubes is stricter: it drops all traffic from a qube when one of its names doesn't resolve. Part of #239.

The third commit updates `qubes-firewall.sha256`.

Not in this PR: the rest of #239 (DNS queries through an OpenBSD-like NetVM attached with `--ipv4-gw`, and the source-port check in `My_nat.free_udp_port`) needs larger changes. Client-to-client traffic, also mentioned in #238, is unchanged. Since 87df5bd it is left to the sender's rules on purpose.

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6). Throwaway qubes: a Fedora 44 client, the Mirage firewall (PVH, 64 MB), and a netvm without uplink that serves DNS on 10.139.1.1, UDP echo and HTTP. Every frame the firewall sent to the netvm was captured. The stock kernel is upstream `main` (`a2be6be5...`, same as the committed hash), the patched one is this branch (`2b0631490d0c...`, built twice with the project's Dockerfile, same hash both times).

| Client rules and probe | stock | this PR |
|---|---|---|
| `accept proto=udp specialtarget=dns`, `drop`: DNS over UDP to 10.139.1.1 | answered | answered |
| same rules: DNS over TCP to 10.139.1.1 | dropped | dropped |
| same rules: UDP to 198.51.100.7:9999, to 198.51.100.7:53, to 10.139.1.1:9999 | **all forwarded** | dropped |
| `drop dsthost=evil.example`, `accept`, DNS up: TCP to evil.example's IP / HTTP elsewhere | dropped / works | dropped / works |
| same rules, DNS not answering: TCP to evil.example's IP | **forwarded** | dropped |
| same rules, DNS not answering: HTTP elsewhere | works | dropped |
| `accept dsthost=good.example`, `drop`, DNS not answering | not run | dropped (accept rule skipped, as before) |

With default rules both kernels behave the same: DNS over UDP and TCP, HTTP, UDP echo and a plain TCP connect all work. Changing the rules with `qvm-firewall` while the firewall runs takes effect at once (a `drop proto=udp dstports=9999` rule stops the UDP echo, `qvm-firewall reset` restores it). `ocamlformat --check` (0.27.0) is clean. Not tested with an OpenBSD NetVM or with a real uplink.

#241 also changes `qubes-firewall.sha256`, so whichever PR is merged second needs that hash regenerated. I'll rebase and rebuild this one if #241 goes in first.

Written with AI assistance.
