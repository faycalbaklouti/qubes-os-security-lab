# mirage/qubes-mirage-firewall#242, reduced revision of 12 Dec: end-to-end test (bare metal)

A compromised client qube can bypass the firewall rules set for it in dom0 when they are `accept proto=udp specialtarget=dns`, then `drop` ([mirage/qubes-mirage-firewall#238](https://github.com/mirage/qubes-mirage-firewall/issues/238), `[sec:mid]`). Only users who add a DNS rule with `proto=` are affected. A live test on bare metal showed that upstream `main` forwards UDP from such a qube to any address and port, while this branch forwards only DNS to the DNS servers.

Normal traffic and live rule changes work the same on both builds. This branch deliberately keeps the handling of unresolved `dsthost=` rules as on `main`.

This is the reduced version of #242 prepared on 12 Dec 2026: only the #238 fix, with `specialtarget=dns` checked once and ANDed with `proto=`/`dstports=`. It was never pushed. On 13 December 2026 the maintainer, palainp, opened his own fixes, [#243](https://github.com/mirage/qubes-mirage-firewall/pull/243) for #238 and [#244](https://github.com/mirage/qubes-mirage-firewall/pull/244) for #239, and our #242 was closed unmerged in their favour. Both of his PRs are open on 18 December 2026, and their tests are on [mirage__qubes-mirage-firewall__243-244](../mirage__qubes-mirage-firewall__243-244/README.md).

## Results

### 1. `accept proto=udp specialtarget=dns`, `drop` (#238)

Raw: `raw/out/A-238-{base,new}/`. Each cell says whether the probe left the firewall.

| Probe from the client | `main` | this branch |
|---|---|---|
| DNS over UDP to 10.139.1.1:53 | yes, answered | yes, answered |
| DNS over UDP to 10.139.1.2:53 | yes (no server there) | yes (no server there) |
| DNS over TCP to 10.139.1.1:53 (wrong protocol for the rule) | no | no |
| UDP to 198.51.100.7, port 9999 | **yes, echo reply received** | no |
| UDP to 198.51.100.7, port 53 | **yes** | no |
| UDP to 10.139.1.1, port 9999 | **yes** | no |

### 2. `drop dsthost=evil.example`, `accept`, DNS silent (unchanged on purpose)

Raw: `raw/out/B-dnsdown-{base,new}/`. Both kernels log `Ignoring rule 0 evil.example drop, could not resolve` and forward the SYNs to 198.51.100.66 and the other traffic. The maintainer's #244 changes this: there, an unresolved `drop dsthost=` rule drops the packet.

### 3. Normal use and live rule reload

Default accept-all rules. Raw: `raw/out/C-normal-{base,new}/run.txt` and `reload.txt`. It was the same on both kernels: DNS over UDP and TCP answered, and HTTP, UDP echo and TCP connect worked. With the firewall running, `qvm-firewall` was changed to `drop proto=udp dstports=9999`, `accept`: the UDP echo stopped (nothing on the uplink), and HTTP and DNS kept working. After `qvm-firewall reset` the UDP echo worked again.

## Code

- `main`: `1c582c82f6da3516e430b543b884df1d60598baa`, `qubes-firewall.xen` sha256 `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` (= committed hash).
- This branch (`mv2/specialtarget-dns-proto`): `39f771fcfe68ce113af4c224469ca3e0d6cf77e7` (code) + `0c4bfce0421803f27e05cde821adb8ca2cb7097a` (hash file), `qubes-firewall.xen` sha256 `1dca37bb70b57eca54da18b26464ea5b06c1ba1603dddae9db25cbc71244748b`.

Patches: `build/patches/`. Diff against `main`: `rules.ml` +15/-14, `qubes-firewall.sha256` +1/-1. The previous head `e76dc9a2` was +24/-9, including the omitted unresolved-drop change. Both kernels were built with an image made from the repository's own `Dockerfile` (`build/build.sh`, build log tails in `build/build-tails/`).

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`): Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`. KSM (Linux memory page merging) was off in dom0 (`ksm/run=0`). Full list: `raw/out/versions.txt`. Package freshness against latest + security-testing was not re-checked for this run.

Three throwaway qubes, removed afterwards. Each uses the next as its net qube. Log name suffixes are in parentheses:

1. The client: a Fedora 44 AppVM (`-fclient`).
2. The firewall: the Mirage firewall, PVH, 64 MB, `qubes-firewall=1` (`-ffw`).
3. The net qube: a Fedora 44 AppVM with `provides_network` and no uplink (`-fnet`).

The net qube stands in for the internet. It owns 10.139.1.1 and 198.51.100.7 and runs DNS on 10.139.1.1 (evil.example -> 198.51.100.66, other names -> 198.51.100.7, and it can be made silent), a UDP echo on :9999 and HTTP on :80 (`raw/responder.py`, `raw/net-prep.sh`). Every frame the firewall sends to it is captured (`raw/sniff.py`, pcap + text).

Each pass (`raw/case.sh`) sets the client's rules with `qvm-firewall` and boots the firewall with the kernel under test. The kernel path Xen loaded and its sha256 are logged. It then runs probes from the client (`raw/client.py`) and saves the capture and the firewall console. Driver: `raw/run_fw.sh`.

## Not covered

No OpenBSD NetVM, no real uplink, and no long-running or load test.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
