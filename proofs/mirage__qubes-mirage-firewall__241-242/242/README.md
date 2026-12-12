# mirage/qubes-mirage-firewall#242: end-to-end test on Qubes OS 4.3.2 (bare metal)

The stock firewall forwards traffic that the client's rules should block in two cases, and the
patched build drops it. Normal browsing-style traffic and live rule changes work the same on both.

## Setup

Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53`,
dom0 kernel 6.18.64. Versions are in `../raw/versions.txt`. Package freshness against
latest + security-testing was not checked for this run.

Three throwaway qubes, deleted afterwards:

    e2e-q-client (Fedora 44 AppVM, 10.137.0.5)
      -> e2e-q-fw (Mirage unikernel, PVH, 64 MB, 10.137.0.4, created as in the project README)
      -> e2e-q-net (Fedora 44 AppVM, provides_network, no uplink)

`e2e-q-net` stands in for the internet. It owns 10.139.1.1 and 198.51.100.7 and runs a small DNS
server (evil.example -> 198.51.100.66, any other name -> 198.51.100.7; can be told to stay silent),
a UDP echo on :9999 and HTTP on :80 (`../raw/responder.py`, `../raw/net-prep.sh`). Every frame the
firewall sends to `e2e-q-net` is captured there (`../raw/sniff.py`, pcap + text).

Each pass (`../raw/case.sh`) sets the client's rules with `qvm-firewall`, boots the firewall with
the kernel under test (Xen's `xl list -l` kernel path and its sha256 are logged), runs probes from
the client (`../raw/client.py`), and saves the capture and the firewall console.

| Kernel | Source | sha256 of `qubes-firewall.xen` |
|---|---|---|
| stock | upstream `main` 1c582c8 | `a2be6be5...` (= upstream `qubes-firewall.sha256`) |
| patched | PR head e76dc9a | `2b063149...` (= PR `qubes-firewall.sha256`) |

Both were built with the project's Dockerfile image.

## 1. `specialtarget=dns` with `proto=udp` (#238)

Rules: `accept proto=udp specialtarget=dns`, `drop`. Raw: `../raw/out/A-238-{stock,patched}/`.

| Probe from client | stock: left the firewall? | patched: left the firewall? |
|---|---|---|
| DNS over UDP to 10.139.1.1:53 | yes, answered | yes, answered |
| DNS over UDP to 10.139.1.2:53 | yes | yes |
| DNS over TCP to 10.139.1.1:53 (wrong protocol) | no | no |
| UDP to 198.51.100.7:9999 | **yes, echo reply received** | no |
| UDP to 198.51.100.7:53 | **yes** | no |
| UDP to 10.139.1.1:9999 | **yes** | no |

## 2. `drop dsthost=` while DNS is down (part of #239)

Rules: `drop dsthost=evil.example`, `accept`. Raw: `../raw/out/B-*`.

| Probe | stock, DNS up | patched, DNS up | stock, DNS silent | patched, DNS silent |
|---|---|---|---|---|
| TCP to 198.51.100.66:80 (evil.example) | dropped | dropped | **SYN forwarded** | dropped |
| HTTP to 198.51.100.7 | works | works | works | dropped |
| UDP echo 198.51.100.7:9999 | works | works | forwarded | dropped |

Stock console: `Ignoring rule 0 evil.example drop, could not resolve`. Patched console:
`Could not resolve 0 evil.example drop, dropping as if it matched`. With DNS silent the patched
firewall sends only its own DNS queries.

An unresolved accept rule is still skipped (patched, rules `accept dsthost=good.example`, `drop`,
`../raw/out/E-*`): with DNS up HTTP and UDP to 198.51.100.7 work; with DNS silent both are dropped
by the final `drop` and the console says `Ignoring rule 0 good.example accept, could not resolve`.

## 3. Normal use and live rule reload

Default accept-all rules. Raw: `../raw/out/C-normal-{stock,242}/run.txt` and `reload.txt`.
Same results on both kernels: DNS over UDP and TCP answered, HTTP works, UDP echo works, a plain TCP
connect works. With the firewall running, `qvm-firewall` was changed to `drop proto=udp
dstports=9999`, `accept`: UDP echo stopped (nothing on the uplink), HTTP and DNS kept working.
After `qvm-firewall reset` UDP echo worked again. The console shows `New firewall rules` each time.

## Not covered

No OpenBSD NetVM, no real uplink to the internet, no long-running or load test.
