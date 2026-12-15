# Thread https://github.com/mirage/qubes-mirage-firewall/pull/243 as read on 2026-12-14T15:51Z (GitHub API)

Pull request "Fix speacial and proto" by palainp, open, created 2026-12-13T13:01:23Z, last update 2026-12-13T16:55:26Z. Labels: none.

## Opening text by palainp

This PR should supersed #242 and fix the first point in #238. Instead of #242 (to which multiple match variants have been added, though I don't really understand why), I have separated the evaluation of proto from specialrule here, and both must succeed before the destination is checked.
@faycalbaklouti, would you mind to check whether this pull request correctly resolves #238 in your case? Please note that I have not included the fixes for issue #239; these will be the subject of a separate PR.

Regarding the second point in issue #238, we should probably disallow communication between client AppVMs and only permit such communication if a dedicated rule is defined by the user. Currently, the default accept rules from Qubes allow this communication.
Since this change could alter the user experience, it probably justifies a separate PR.


## comment 7676363623 by faycalbaklouti (ours), 2026-12-13T16:55:26Z

Yes, #243 fixes point 1 of #238 in my test. With `accept proto=udp specialtarget=dns` (or `proto=tcp`) followed by `drop`, only DNS to the Qubes DNS addresses on port 53 leaves the firewall now. Current main still forwards UDP (or TCP) to any address and port.

I ran current main (`80bdb884`) and this branch (`9a2b99ed`) on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with a Fedora 44 client behind the firewall. The netvm has no uplink: it serves DNS on 10.139.1.1, a UDP echo and HTTP on 198.51.100.7, and records every frame the firewall sends it.

| Client rules | Probe | main | #243 |
|---|---|---|---|
| `accept proto=udp specialtarget=dns`, `drop` | DNS over UDP to 10.139.1.1 | answered | answered |
| same | UDP to 198.51.100.7:9999, 198.51.100.7:53, 10.139.1.1:9999 | **forwarded** | dropped |
| `accept proto=tcp specialtarget=dns`, `drop` | DNS over TCP to 10.139.1.1 | answered | answered |
| same | TCP to 198.51.100.7:80, 198.51.100.7:53, 10.139.1.1:9999 | **forwarded** | dropped |

What the netvm received from the firewall with the UDP rules (long lines cut):

```text
# main: the three non-DNS probes leave the firewall
1797177458.303 vif411.0 UDP 10.137.0.7:21252 > 198.51.100.7:9999 payload=b'A-ext-9999'
1797177458.304 vif411.0 UDP 10.137.0.7:12203 > 198.51.100.7:53 payload=b'A-ext-53'
1797177460.307 vif411.0 UDP 10.137.0.7:8906 > 10.139.1.1:9999 payload=b'A-dns-9999'
# #243: only the two DNS queries leave
1797177488.571 vif413.0 UDP 10.137.0.7:25781 > 10.139.1.1:53 payload=b';\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com
1797177488.572 vif413.0 UDP 10.137.0.7:14816 > 10.139.1.2:53 payload=b'+\xd0\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com
```

On main the client's own queries to the root DNS servers went out too; with #243 they are dropped.

Everything else gave the same results on both builds: default rules (DNS over UDP and TCP, HTTP, UDP echo, TCP connect, ping), a rule change with `qvm-firewall` while the firewall runs, `accept specialtarget=dns` without `proto=`, `accept proto=udp dstports=9999` with `accept proto=icmp`, and `dsthost=` drop and accept rules. I also merged main, #243 and #244 locally (only `qubes-firewall.sha256` conflicts) and got the same results on that build.

The image I built from the head with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR (`f6105eb7...`). Since #241 was merged, the branch conflicts with main only in that file. I'll close #242 in favour of this PR.

Full traces of the runs above (verbatim; only lab host names removed):

[[FOLD: #238 point 1, <code>accept proto=udp specialtarget=dns</code>, <code>drop</code>: main, then #243 | 9934 chars, 102 lines]]

[[FOLD: #238 point 1, <code>accept proto=tcp specialtarget=dns</code>, <code>drop</code>: main, then #243 | 7163 chars, 93 lines]]

[[FOLD: Regression on #243: default rules, live rule change, DNS-only, ports and ICMP, dsthost rules | 21805 chars, 268 lines]]

Full record with commands, versions, raw logs and packet captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/243.md

Written with AI assistance.

