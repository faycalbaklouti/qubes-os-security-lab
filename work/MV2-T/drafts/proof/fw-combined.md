## Both PRs together on current main

Both PRs are based on `1c582c82`, so they don't contain #241 (merged on 13 Dec). I merged current main, #243 and #244 locally (only `qubes-firewall.sha256` conflicts; main's file was kept, so its hash doesn't apply) and ran the key cases on that build (`73b39761...`):

| Case | Result on main + #243 + #244 |
|---|---|
| `A-238udp-comb`, `AT-238tcp-comb` (#238 point 1) | only DNS to the Qubes DNS addresses left the firewall |
| `B-dnsdown-comb` (#239 point 2, DNS not answering) | nothing but the firewall's own DNS queries left the firewall |
| `F-B-dnsup-comb`, `F-E-dnsup-comb` (#239 point 1, OpenBSD-like netvm) | `evil.example` resolved through the gateway and dropped, `good.example` resolved and allowed |
| `N-nxnodata-comb` (NXDOMAIN and NODATA with SOA) | both rules ignored, traffic passes |
| `B-dnsup-comb`, `E-dnsup-comb`, `C-normal-comb` + reload, `F-C-normal-comb` + reload | same as main |

The base of both PRs still uses the unseeded `Random` that #241 replaced, so on their heads the firewall's NAT and DNS source ports repeat the same sequence on every boot (25781, 14816, 54262, ... in the raw logs). On main and on the merged build they differ from boot to boot.
