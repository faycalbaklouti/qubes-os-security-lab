# mirage/qubes-mirage-firewall#241 (Randomconv version): end-to-end test on bare-metal Qubes OS 4.3.2

The stock firewall uses the same NAT source ports in the same order after every boot. With this head the ports differ between boots, normal traffic works, and live rule changes still apply. A separate harness run shows that the old `generate 2` + `mod` version made ports 1024-2048 twice as likely, and that the Randomconv version does not.

After the review comment on #241, `pick_port` uses `1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate`, the same call mirage-tcpip uses for its initial local port. This record tests that head (commit `48746c8`, on top of `15dbfed`).

[mirage/qubes-mirage-firewall#241](https://github.com/mirage/qubes-mirage-firewall/pull/241) was merged on 13 December 2026 with this head. Its merge commit `80bdb884` builds to the same `qubes-firewall.xen` hash as the head tested here, `0c3a2aa7...` ([builds of the #243/#244 record](../mirage__qubes-mirage-firewall__243-244/README.md#what-was-built)).

## Result

NAT source ports seen in the net qube, in order:

| Kernel | Boot | Ports |
|---|---|---|
| stock 1c582c8 | 1 | 25781 14816 54262 37580 30132 |
| stock 1c582c8 | 2 | 25781 14816 54262 37580 30132 |
| stock 1c582c8 | 3 | 25781 14816 54262 37580 30132 |
| this head `48746c8` | 1 | 58528 36315 51187 65486 40434 |
| this head `48746c8` | 2 | 18528 45229 38517 63494 63631 |
| this head `48746c8` | 3 | 46060 55158 48021 5414 56005 |

The stock ports are the same ones the earlier record saw on 12 boots. All five probes got replies on every boot of both kernels. Raw: `raw/out/D-stock-boot*/`, `raw/out/D-241rc-boot*/` (`run.txt`, `netvm-uplink.txt`, pcap, firewall console).

## Normal use: live rule change

After the third boot of each kernel (`raw/reload.sh`), `qvm-firewall` was changed to `drop proto=udp dstports=9999`, `accept` while the firewall was running. The UDP echo stopped (nothing left the firewall), and HTTP and DNS kept working. `qvm-firewall reset` brought the echo back. It was the same on both kernels, and the console logs `New firewall rules` each time (`raw/out/*-boot3/reload.txt`). No firewall console had an `ERROR`, exception or fatal line.

## Harness: port distribution

`raw/bias.ml` compiles randomconv 0.2.0 (the version the build vendors) with both versions of `pick_port`. A fixed-seed byte generator stands in for `Mirage_crypto_rng.generate`, and the harness draws 200 x 64511 ports from each version (OCaml 5.5.2 in the build image). Output (`raw/bias.log`):

```text
old (generate 2, mod 64511): 12902200 draws, ports seen 1024..65534, mean hits per port: 1024-2048 393.5, 2049-65534 196.9, ratio 2.00
new (Randomconv.int ~bound:64511): 12902200 draws, ports seen 1024..65534, mean hits per port: 1024-2048 200.4, 2049-65534 200.0, ratio 1.00
```

`ocamlformat 0.27.0 --check *.ml *.mli` is clean (`raw/ocamlformat.log`).

## Setup

Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53`, dom0 kernel 6.18.64. KSM (Linux memory page merging) was off in dom0. Versions: `raw/versions.txt`. Package freshness against latest + security-testing was not checked for this run.

Three throwaway qubes were deleted afterwards. They have the same layout and scripts as the earlier #241/#242 record, `proofs/mirage__qubes-mirage-firewall__241-242/`, with other qube names. Each uses the next as its net qube. Log name suffixes are in parentheses:

1. The client: a Fedora 44 AppVM (`-client`).
2. The firewall: the Mirage unikernel, PVH, 64 MB, created as in the project README (`-fw`).
3. The net qube: a Fedora 44 AppVM with `provides_network` and no uplink, serving local DNS, UDP echo and HTTP (`-net`).

Every frame the firewall sends to the net qube is captured there. Each pass (`raw/case.sh`, driven by `raw/runall.sh`) boots the firewall with the kernel under test, and Xen's kernel path and sha256 are logged. The client then sends five probes: DNS over UDP, DNS over TCP, HTTP, UDP echo, TCP connect.

| Kernel | Source | sha256 of `qubes-firewall.xen` |
|---|---|---|
| stock | upstream `main` 1c582c8 | `a2be6be5...` |
| this head | `48746c8` | `0c3a2aa7...` |

Both hashes match `qubes-firewall.sha256` in their respective commits.

Both were built with the project's Dockerfile image (`podman run ... -v <tree>:/tmp/orb-build`, image `e0e437f1...`, the same image as the earlier record). The new head was built twice from clean trees with the same hash (`raw/build.txt`).

## Not covered

No real uplink, and no long-running or load test. The live test shows that the ports change between boots. The distribution claim rests on the harness, not on the live captures.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
