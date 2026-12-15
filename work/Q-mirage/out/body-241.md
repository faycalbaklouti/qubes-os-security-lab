`my_nat.ml` picks NAT and internal DNS source ports with `Stdlib.Random.int`. Nothing seeds `Stdlib.Random` in the unikernel, so the ports follow the same sequence after every boot.

This switches to `Mirage_crypto_rng.generate`, which `my_dns.ml` already uses. The generated `mirage/main.ml` initializes that RNG before `Unikernel.start`, so it is ready before the first port is picked.

Fixes #240

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) with a throwaway client, the Mirage firewall and a netvm, capturing in the netvm. The kernel is this branch built with the project's Dockerfile (`74e92df2...`, same as the committed hash).

| Kernel | Boot | NAT source ports of the first five connections |
|---|---|---|
| `main` | 1 | 25781 14816 54262 37580 30132 |
| `main` | 2 | 25781 14816 54262 37580 30132 |
| this PR | 1 | 7868 8273 52855 12459 45109 |
| this PR | 2 | 61640 3184 21838 14094 63183 |

DNS over UDP and TCP, HTTP, UDP echo and a TCP connect all work on both boots, and a rule change with `qvm-firewall` takes effect while running. `ocamlformat --check` (0.27.0) is clean. Not tested with a real uplink.

#242 also changes `qubes-firewall.sha256`, so whichever PR is merged second needs that hash regenerated. I'll rebase and rebuild this one if #242 goes in first.

Written with AI assistance.
