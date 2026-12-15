Yes, #14 fixes both points of #12 in my test. dnshole now answers `127.0.0.1` for a blocked name even when the client reuses its UDP source port. Packets with a spoofed source address no longer get past the client interface.

I ran main and this branch on bare-metal Qubes OS 4.3.2, with a Fedora 44 client, the dnshole qube and a netvm without uplink that answered DNS on 10.139.1.1:

| Probe from the client | main `2ea93b74` | #14 `db3cdc8d` |
|---|---|---|
| default mode: allowed `example.com`, then blocked `tracker.example.com` from the same UDP source port 53111 | blocked name answered by the netvm | `127.0.0.1` |
| `--pass=true`: listed `tracker.example.com`, then unlisted `example.com` from port 53111 | unlisted name answered by the netvm | `127.0.0.1` |
| both modes: two DNS queries with the spoofed source address 10.137.0.250 | processed, with `10.137.0.250 does not exist as a client` in the log | dropped: `Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)` |

In default mode, the blocked name and both spoofed queries reached the netvm on main, and none of them did on #14.

In both modes, main and #14 also matched on allowed and blocked names and on DNS sent to port 5353 of the resolver address. Both builds passed ping to the resolver and to another host, and HTTP to another host. Main and #14 both dropped non-DNS UDP and TCP sent to the resolver address, and #14 now logs them. I didn't test the notification popup, `--subdomains=true`, or a real uplink.

I built the image from `db3cdc8d` with the project's Dockerfile. Its hash matches the `qubes-dnshole.sha256` in this PR. [The test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/08047201c706a216017d33145d4b82902788787a/proofs/palainp__qubes-mirage-dnshole__14/README.md) has the versions and each result, and says where the test scripts, raw logs and packet captures are.

I closed #13 in favour of this PR.

Written with AI assistance (tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2).
