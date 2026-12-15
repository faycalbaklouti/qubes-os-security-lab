# mirage/qubes-mirage-firewall#242, reduced revision: end-to-end test (bare metal)

This is the reduced version of #242 prepared on 12 Dec 2026: only the #238 fix, with `specialtarget=dns`
checked once and ANDed with `proto=`/`dstports=`. It was not pushed to the PR at the time of this record.
With `accept proto=udp specialtarget=dns`, `drop`, upstream `main` forwards UDP to any address and port; this
branch forwards only DNS to the DNS servers. Normal traffic and live rule changes work the same on both. The
behaviour for unresolved `dsthost=` rules is unchanged (same as `main`), on purpose.

## Code

| | Commit | `qubes-firewall.xen` sha256 |
|---|---|---|
| `main` | `1c582c82f6da3516e430b543b884df1d60598baa` | `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` (= committed hash) |
| this branch (`mv2/specialtarget-dns-proto`) | `39f771fcfe68ce113af4c224469ca3e0d6cf77e7` (code) + `0c4bfce0421803f27e05cde821adb8ca2cb7097a` (hash file) | `1dca37bb70b57eca54da18b26464ea5b06c1ba1603dddae9db25cbc71244748b` |

Patches: `build/patches/`. Diff against `main`: `rules.ml` +15/-14, `qubes-firewall.sha256` +1/-1 (the
previous PR head `e76dc9a2` was +24/-9, including the unresolved-drop change now moved to a question in #239).
Both kernels were built with an image made from the repository's own `Dockerfile` (`build/build.sh`, build log
tails in `build/build-tails/`); the `main` build reproduces the committed hash.

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`): Xen 4.19.6
(`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`,
`qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`. KSM off in dom0 (`ksm/run=0`). Full list:
`raw/out/versions.txt`. Package freshness against latest + security-testing was not re-checked for this run.

Throwaway qubes, removed afterwards:

    e2e-mv2-fclient (Fedora 44 AppVM)
      -> e2e-mv2-ffw (Mirage firewall, PVH, 64 MB, qubes-firewall=1)
      -> e2e-mv2-fnet (Fedora 44 AppVM, provides_network, no uplink)

`e2e-mv2-fnet` stands in for the internet: it owns 10.139.1.1 and 198.51.100.7 and runs DNS on 10.139.1.1
(evil.example -> 198.51.100.66, other names -> 198.51.100.7; can be made silent), a UDP echo on :9999 and HTTP
on :80 (`raw/responder.py`, `raw/net-prep.sh`). Every frame the firewall sends to it is captured
(`raw/sniff.py`, pcap + text). Each pass (`raw/case.sh`) sets the client's rules with `qvm-firewall`, boots the
firewall with the kernel under test (the kernel path Xen loaded and its sha256 are logged), runs probes from the
client (`raw/client.py`) and saves the capture and the firewall console. Driver: `raw/run_fw.sh`.

## Results

### 1. `accept proto=udp specialtarget=dns`, `drop` (#238)

Raw: `raw/out/A-238-{base,new}/`.

| Probe from the client | `main`: left the firewall? | this branch |
|---|---|---|
| DNS over UDP to 10.139.1.1:53 | yes, answered | yes, answered |
| DNS over UDP to 10.139.1.2:53 | yes (no server there) | yes (no server there) |
| DNS over TCP to 10.139.1.1:53 (wrong protocol for the rule) | no | no |
| UDP to 198.51.100.7:9999 | **yes, echo reply received** | no |
| UDP to 198.51.100.7:53 | **yes** | no |
| UDP to 10.139.1.1:9999 | **yes** | no |

### 2. `drop dsthost=evil.example`, `accept`, DNS silent (unchanged on purpose)

Raw: `raw/out/B-dnsdown-{base,new}/`. Both kernels log `Ignoring rule 0 evil.example drop, could not resolve`
and forward the SYNs to 198.51.100.66 and the other traffic. This branch doesn't change that; the choice is asked
in #239.

### 3. Normal use and live rule reload

Default accept-all rules. Raw: `raw/out/C-normal-{base,new}/run.txt` and `reload.txt`. Same on both kernels: DNS
over UDP and TCP answered, HTTP works, UDP echo works, TCP connect works. With the firewall running,
`qvm-firewall` was changed to `drop proto=udp dstports=9999`, `accept`: UDP echo stopped (nothing on the uplink),
HTTP and DNS kept working. After `qvm-firewall reset` UDP echo worked again.

## Not covered

No OpenBSD NetVM, no real uplink, no long-running or load test.
