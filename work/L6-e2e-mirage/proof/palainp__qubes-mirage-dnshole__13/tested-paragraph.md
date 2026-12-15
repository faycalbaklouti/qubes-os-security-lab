### How this was tested

I ran `main` (`2ea93b74`) and this PR's head (`7781c7e8`) end to end on bare-metal Qubes OS 4.3.2 (Xen `4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, KSM off). Both unikernels match the `qubes-dnshole.sha256` in their commit. The PR head was built with the project's `Dockerfile` and passes `ocamlformat 0.27.0 --check`.

The setup was a Fedora 44 client (`10.137.0.64`) behind a `qubes-mirage-dnshole` PVH qube behind a Fedora 44 NetVM serving DNS on `10.139.1.1:53` and `:5353`. The blocklist contained `blocked.example.test` and `tracker.example.com`.

| Test | `main` | This PR |
|---|---|---|
| Blocked `tracker.example.com` after an allowed query from the same UDP port | `198.51.100.99` (bypass) | `127.0.0.1` |
| Spoofed source `10.137.0.250` from `10.137.0.64` | Processed | Dropped at VIF ingress |
| DNS for `tracker.example.com` to `10.139.1.1:5353` | `127.0.0.1` | `127.0.0.1` |
| Non-DNS UDP to `:5353`, TCP to `:53` and `:5353` | Dropped | Dropped |
| Allowed DNS, blocked DNS, ping, HTTP | Pass | Pass |

Not tested: `--pass=true`, `--subdomains=true`, and the `qubes.Notifications` popup. The pcaps caught only ARP frames because the capture window ended before the probe ran. The results come from the probe replies and unikernel console logs.

Full traces, logs and setup details: <PROOF_URL>
