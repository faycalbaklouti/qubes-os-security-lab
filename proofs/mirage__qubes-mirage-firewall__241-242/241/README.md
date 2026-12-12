# mirage/qubes-mirage-firewall#241: end-to-end test on Qubes OS 4.3.2 (bare metal)

The stock firewall uses the same NAT source ports in the same order after every boot. With the
patch the ports differ between boots, and normal traffic works the same.

Same bare-metal setup and scripts as `../242/README.md` (Xen 4.19.6, `qubes-core-dom0-4.3.53`,
throwaway client -> Mirage firewall -> netvm, capture in the netvm). The client sends the same
five probes after each boot (DNS over UDP, DNS over TCP, HTTP, UDP echo, TCP connect, all with
default accept-all rules). Raw: `../raw/out/D-*`.

| Kernel (sha256) | Boot | NAT source ports seen in the netvm, in order |
|---|---|---|
| stock 1c582c8 (`a2be6be5...`) | 1 | 25781 14816 54262 37580 30132 |
| stock 1c582c8 (`a2be6be5...`) | 2 | 25781 14816 54262 37580 30132 |
| PR #241 head (`74e92df2...`) | 1 | 7868 8273 52855 12459 45109 |
| PR #241 head (`74e92df2...`) | 2 | 61640 3184 21838 14094 63183 |

All 12 boots in this run without this change (stock, and the #242 build, which does not include it)
used 25781 as the first NAT source port (first line of each `../raw/out/*/netvm-uplink.txt`).

All five probes got replies on both #241 boots. After boot 2, a live `qvm-firewall` change to
`drop proto=udp dstports=9999`, `accept` blocked the UDP echo and kept HTTP and DNS working, and
`qvm-firewall reset` restored it (`../raw/out/D-241-boot2/reload.txt`).

Not covered: no real uplink, no long-running test, no statistical test of the port distribution.
