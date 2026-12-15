# palainp/qubes-mirage-dnshole#13, smaller alternative: end-to-end test (bare metal)

A smaller version of #13 prepared on 12 Dec 2026, to be offered to the maintainer as an option (not pushed to
the PR at the time of this record). It keeps the anti-spoofing check from #13 unchanged and replaces the
`handle_private` reorganisation with a smaller change: packets to `dns0`/`dns1` skip the NAT lookup, and
`nat_and_forward` reuses an existing NAT entry. The DNS block and the TCP path stay as on `main`.

On `main`, a blocked name sent from a UDP source port that was already used for an allowed query got the real
address. With this branch it gets the sinkhole answer. Spoofed client packets are dropped. Everything else in the
probe set behaves as on `main`.

## Code

| | Commit | `qubes-dnshole.xen` sha256 |
|---|---|---|
| `main` | `2ea93b74cb2dd6fb74af8bd25fe31c52959c3883` | `59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92` (= committed hash) |
| this branch (`mv2/dns-before-nat`) | `2be745d59c1ef77dddae9648f6ba9510a8a7848e` (code) + `38ebeb2e1f00ce25681dc634fd71811f0309ebbc` (hash file) | `3810301cfeb82be975e24c1a55a65dc8192602bc10a12076eba8631649a05069` |

Diff against `main`: `unikernel.ml` +27/-8 (DNS part +15/-7, anti-spoofing +12/-1), hash file +1/-1. The current
PR head `7781c7e8` is +112/-118. `ocamlformat 0.27.0` (the repository's `.ocamlformat`) leaves the file unchanged.
Built with an image made from the repository's `Dockerfile`; the `main` build reproduces the committed hash.

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), Xen 4.19.6
(`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`. KSM off in dom0.

Throwaway qubes, removed afterwards: `e2e-mv2-dcli` (Fedora 44 client) -> `e2e-mv2-dns` (dnshole, PVH, 128 MB,
root volume = `tracking.tar` with `blocked.example.test` and `tracker.example.com`) -> `e2e-mv2-dnet` (Fedora 44
netvm, no uplink). `e2e-mv2-dnet` answers DNS on 10.139.1.1 ports 53 and 5353 (`example.com` -> 93.184.215.14,
names with `tracker`/`blocked` -> 198.51.100.99) and serves TCP 53, 5353 and HTTP on 93.184.215.14
(`raw/dnshole_e2e.py serve`). The probes run in the client (`raw/dnshole_e2e.py probe 10.137.0.250`); driver
`raw/run_dnshole.sh`, same scripts as the earlier #13 record with renamed qubes.

## Results

| Probe from the client | `main` | this branch |
|---|---|---|
| 1 `example.com` | 93.184.215.14 | 93.184.215.14 |
| 2 `blocked.example.test` | 127.0.0.1 | 127.0.0.1 |
| 3a `example.com` from UDP port 53111 | 93.184.215.14 | 93.184.215.14 |
| 3b `tracker.example.com` from the same port 53111 | **198.51.100.99 (real address)** | 127.0.0.1 |
| 4 two queries with spoofed source 10.137.0.250 | processed: `10.137.0.250 does not exist as a client` | dropped: `Dropping spoofed IPv4 packet ... (src=10.137.0.250, dst=10.139.1.1)` |
| 5a `tracker.example.com` to 10.139.1.1:5353 | 127.0.0.1 | 127.0.0.1 |
| 5b non-DNS UDP to 10.139.1.1:5353 | dropped | dropped |
| 5c TCP to 10.139.1.1:53 and :5353 | dropped | dropped (no new log line; same path as `main`) |
| 6 ping 10.139.1.1, ping and HTTP to 93.184.215.14 | work | work |

Raw: `raw/out/{base,new}/run.txt`, consoles, pcaps.

## Not covered

No real upstream resolver, no long-running test, no IPv6.
