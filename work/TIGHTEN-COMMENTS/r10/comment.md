Yes, #243 fixes point 1 of #238 in my test. I closed #242 in favour of this PR.

With `accept proto=udp specialtarget=dns` followed by `drop`, the firewall now forwards only DNS over UDP to the Qubes DNS addresses on port 53. With `proto=tcp`, it forwards only DNS over TCP. On main and on #243, the netvm answered the DNS query to 10.139.1.1 over the protocol each rule allowed. On main, the firewall also forwarded the probes in the table:

| Client rules | Other probes | main `80bdb884` | #243 `9a2b99ed` |
|---|---|---|---|
| `accept proto=udp specialtarget=dns`, `drop` | UDP to 198.51.100.7:9999, 198.51.100.7:53, 10.139.1.1:9999 | **forwarded** | dropped |
| `accept proto=tcp specialtarget=dns`, `drop` | TCP to 198.51.100.7:80, 198.51.100.7:53, 10.139.1.1:9999 | **forwarded** | dropped |

The regression checks gave the same results on both images: default rules, a rule change while the firewall ran, a DNS rule without a protocol, port and ICMP rules, and rules with host names.

I ran both images on bare-metal Qubes OS 4.3.2, with a Fedora 44 client behind the firewall. The netvm had no uplink. It answered DNS on 10.139.1.1 and served a UDP echo and HTTP on 198.51.100.7. It also recorded every frame the firewall sent it.

I built the image from the PR head with the project's Dockerfile. Its hash matches the `qubes-firewall.sha256` in this PR. Since #241 was merged, this PR conflicts with main only in that file. I also merged main, #243 and #244 locally. With each pair of rules in the table, the merged firewall still let only DNS to the Qubes DNS addresses leave. With default rules and a rule change, it also gave the same results as main.

[243.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/243.md) has the result of each case, and [traces-243.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/traces-243.md) has the console and capture output. [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/README.md) describes the setup, the builds and the merge.

Written with AI assistance (tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2).
