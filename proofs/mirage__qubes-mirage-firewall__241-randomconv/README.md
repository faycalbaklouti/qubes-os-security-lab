# mirage/qubes-mirage-firewall#241 (Randomconv version): end-to-end test on Qubes OS 4.3.2 (bare metal)

After the review comment on #241, `pick_port` now uses
`1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate`, the same call mirage-tcpip
uses for its initial local port. This record tests that head (commit `48746c8`, on top of `15dbfed`).

The stock firewall uses the same NAT source ports in the same order after every boot. With this head
the ports differ between boots, normal traffic works, and live rule changes still apply. A separate
harness run shows the old `generate 2` + `mod` version made ports 1024-2048 twice as likely, and the
Randomconv version does not.

## Setup

Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53`,
dom0 kernel 6.18.64, KSM off in dom0. Versions: `raw/versions.txt`. Package freshness against
latest + security-testing was not checked for this run.

Three throwaway qubes, deleted afterwards (same layout and scripts as the earlier #241/#242 record,
`proofs/mirage__qubes-mirage-firewall__241-242/`, only the qube names changed):

    e2e-mf241-client (Fedora 44 AppVM)
      -> e2e-mf241-fw (Mirage unikernel, PVH, 64 MB, created as in the project README)
      -> e2e-mf241-net (Fedora 44 AppVM, provides_network, no uplink; local DNS, UDP echo, HTTP)

Every frame the firewall sends to `e2e-mf241-net` is captured there. Each pass (`raw/case.sh`, driven by
`raw/runall.sh`) boots the firewall with the kernel under test (Xen's kernel path and sha256 are logged)
and sends five probes from the client: DNS over UDP, DNS over TCP, HTTP, UDP echo, TCP connect.

| Kernel | Source | sha256 of `qubes-firewall.xen` |
|---|---|---|
| stock | upstream `main` 1c582c8 | `a2be6be5...` (= upstream `qubes-firewall.sha256`) |
| this head | `48746c8` | `0c3a2aa7...` (= `qubes-firewall.sha256` in the commit) |

Both were built with the project's Dockerfile image (`podman run ... -v <tree>:/tmp/orb-build`, image
`e0e437f1...`, the same image as the earlier record). The new head was built twice from clean trees with
the same hash (`raw/build.txt`).

## Result

| Kernel | Boot | NAT source ports seen in the netvm, in order |
|---|---|---|
| stock 1c582c8 | 1 | 25781 14816 54262 37580 30132 |
| stock 1c582c8 | 2 | 25781 14816 54262 37580 30132 |
| stock 1c582c8 | 3 | 25781 14816 54262 37580 30132 |
| this head `48746c8` | 1 | 58528 36315 51187 65486 40434 |
| this head `48746c8` | 2 | 18528 45229 38517 63494 63631 |
| this head `48746c8` | 3 | 46060 55158 48021 5414 56005 |

The stock ports are the same ones the earlier record saw on 12 boots. All five probes got replies on
every boot of both kernels. Raw: `raw/out/D-stock-boot*/`, `raw/out/D-241rc-boot*/` (`run.txt`,
`netvm-uplink.txt`, pcap, firewall console).

## Regression: live rule change

After the third boot of each kernel (`raw/reload.sh`), `qvm-firewall` was changed to
`drop proto=udp dstports=9999`, `accept` while the firewall was running: the UDP echo stopped (nothing
left the firewall), HTTP and DNS kept working. `qvm-firewall reset` brought the echo back. Same on both
kernels; the console logs `New firewall rules` each time (`raw/out/*-boot3/reload.txt`). No `ERROR`,
exception or fatal line in any firewall console.

## Harness: port distribution

`raw/bias.ml` compiles randomconv 0.2.0 (the version the build vendors) with both versions of
`pick_port`, fed by a fixed-seed byte generator in place of `Mirage_crypto_rng.generate`, and draws
200 x 64511 ports from each (OCaml 5.5.2 in the build image). Output (`raw/bias.log`):

    old (generate 2, mod 64511): 12902200 draws, ports seen 1024..65534, mean hits per port: 1024-2048 393.5, 2049-65534 196.9, ratio 2.00
    new (Randomconv.int ~bound:64511): 12902200 draws, ports seen 1024..65534, mean hits per port: 1024-2048 200.4, 2049-65534 200.0, ratio 1.00

`ocamlformat 0.27.0 --check *.ml *.mli` is clean (`raw/ocamlformat.log`).

## Not covered

No real uplink, no long-running or load test. The live test shows the ports change between boots; the
distribution claim rests on the harness, not on the live captures.
