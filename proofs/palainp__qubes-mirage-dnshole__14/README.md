# palainp/qubes-mirage-dnshole#14: end-to-end test on bare-metal Qubes OS 4.3.2

palainp asked on #14 whether the PR fixes palainp/qubes-mirage-dnshole#12. In this test it does, for both points: a blocked name sent from a reused UDP source port gets `127.0.0.1`, and queries with a spoofed source address are dropped. Allowed names, ICMP and HTTP keep working, in deny mode and with `--pass=true`.

[palainp/qubes-mirage-dnshole#14](https://github.com/palainp/qubes-mirage-dnshole/pull/14) was merged on 15 December 2026, and #12 is closed.

| Probe from the client qube | main `2ea93b74` | #14 `db3cdc8d` |
|---|---|---|
| point 2: a name sent from a reused UDP source port | real address | `127.0.0.1` |
| point 2, with `--pass=true` | real address | `127.0.0.1` |
| point 1: two queries with a spoofed source address | processed | dropped at the client interface |

1. Point 2: the allowed name `example.com`, then the blocked `tracker.example.com` from the same UDP source port 53111. main answered the blocked name with its real address `198.51.100.99`.
2. The same with `--pass=true`: the listed `tracker.example.com`, then the unlisted `example.com` from port 53111. main answered the unlisted name with its real address `93.184.215.14`.
3. Point 1: two DNS queries with the spoofed source address `10.137.0.250`.

For the spoofed queries, main logs `10.137.0.250 does not exist as a client` when the replies come back. #14 logs `Incorrect source IP 10.137.0.250 in IP packet from 10.137.0.16 (dropping)`.

Three arms: `2ea93b74` was `main` at the time of the test and is the base of #14, so the "PR reverted" arm is the same image as the "before" arm.

## What left dnshole (capture on its vif in the netvm; 10.137.0.15 is the dnshole qube)

```text
# main: the blocked name on the reused port and the two spoofed queries reach the netvm
1797178509.960 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x0c84 tot=65 UDP 22106->53 ulen=45 mf=0 dns_q='tracker.example.com'
1797178509.961 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 54749->53 ulen=45 mf=0 dns_q='spoofed.example.com'
1797178509.961 vif476.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1337 tot=65 UDP 54749->53 ulen=45 mf=0 dns_q='tracker.example.com'
# #14: only the two queries for the allowed name example.com reach the netvm
1797178568.043 vif481.0 10.137.0.15 -> 10.139.1.1 ip_id=0x543f tot=57 UDP 34853->53 ulen=37 mf=0 dns_q='example.com'
1797178568.043 vif481.0 10.137.0.15 -> 10.139.1.1 ip_id=0x5441 tot=57 UDP 28236->53 ulen=37 mf=0 dns_q='example.com'
# main with --pass=true: the unlisted example.com on the reused port 11632 reaches the netvm
1797178629.066 vif488.0 10.137.0.15 -> 10.139.1.1 ip_id=0x1ec6 tot=57 UDP 11632->53 ulen=37 mf=0 dns_q='example.com'
# #14 with --pass=true: only the listed names reach the netvm
1797178689.042 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xd209 tot=66 UDP 18586->53 ulen=46 mf=0 dns_q='blocked.example.test'
1797178689.043 vif494.0 10.137.0.15 -> 10.139.1.1 ip_id=0xd20a tot=65 UDP 8045->53 ulen=45 mf=0 dns_q='tracker.example.com'
```

The spoofed packets were sent: every pass has two frames with source 10.137.0.250 on the client's `eth0` (`out/<pass>/client.txt`). The full per-pass captures are `out/<pass>/uplink.txt` and `.pcap`.

## Must keep working (checked on both builds, in deny mode and with `--pass=true`)

| Behaviour | main | #14 |
|---|---|---|
| allowed names are forwarded | real address | real address |
| blocked names get localhost | 127.0.0.1 | 127.0.0.1 |
| DNS sent to another port of the resolver address is still filtered | filtered | filtered |
| non-DNS UDP to the resolver address is dropped | dropped | dropped (now logged) |
| TCP to the resolver address is dropped | dropped | dropped (now logged) |
| ICMP to the resolver and to another host | rc=0 | rc=0 |
| HTTP to another host | works | works |

Probes in table order:

1. `1_allowed_example_com` (deny mode), `2_blocked_direct` (listed name in `--pass=true` mode).
2. `2_blocked_direct` (deny), `1_allowed_example_com` (`--pass=true`, unlisted).
3. `5a_udp5353_blocked_dns`.
4. `5b_udp5353_nondns_payload`.
5. `5c_tcp53_to_resolver`, `5c_tcp5353_to_resolver`.
6. `6a`, `6b`.
7. `6c_regression_http_93.184.215.14`.

## What was built

Both images were built with the project's own `Dockerfile`, using the same steps as `build-with.sh` (`podman build`, then `podman run --rm -i -v $PWD:/tmp/orb-build:Z`), from a `git archive` of the commit. Both hashes match the committed `qubes-dnshole.sha256`.

- main: `2ea93b74cb2dd6fb74af8bd25fe31c52959c3883`, `dist/qubes-dnshole.xen` sha256 `59ae6ee6da1a7c73f78571a0812fba95d994dee60d6d65e7f4f13513c1a5aa92`.
- #14 head: `db3cdc8d194674a4f8d15867dfedc92441f60955`, `dist/qubes-dnshole.xen` sha256 `ecd2a971b3801838645040d60d7ea2b82f4348ec27f329988b08527a004e4ae4`.

Build logs: `build/logs/build-dh-*.log`.

## Where it ran

Bare-metal Qubes OS 4.3.2 (real Xen, no nesting). KSM (Linux memory page merging) was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`. Test qubes use the Fedora 44 template (`python3-3.14.10`, `nftables-1.1.6`). dom0 package freshness against latest + security-testing was not re-checked (the host's qubes have no network).

Three throwaway qubes, removed afterwards. Their names in the logs end in the suffix given:

1. The client (`-dcli`): Fedora 44.
2. dnshole (`-dns`): PVH, 128 MB, block list `tracking.txt` with `blocked.example.test` and `tracker.example.com`, imported into its root volume.
3. The netvm (`-dnet`): Fedora 44, without uplink, serving DNS on `10.139.1.1:53` and `:5353`, where names containing `tracker` or `blocked` resolve to `198.51.100.99` and others to `93.184.215.14`, plus HTTP on `93.184.215.14:80`.

The client uses the dnshole qube as its netvm, and the dnshole qube uses the test netvm. As in the earlier record for #13, the test netvm has one `netdev ingress` rule that rewrites the destination MAC of frames from dnshole, so that Linux accepts them. dnshole sends those frames to its own MAC. The rule is the same for both builds and unrelated to the change.

Scripts: `run_dnshole2.sh` (driver in dom0), `dnshole_e2e.py` (upstream responder and client probe), `sniff_pcap.py` (captures). Raw output per pass is in `out/<pass>/`: `run.txt`, `dnshole-console.txt`, `uplink.txt`/`.pcap` (frames dnshole sent to the netvm) and `client.txt`/`.pcap` (frames on the client's `eth0`).

## Not covered

The `qubes.Notifications` popup for blocked names, `--subdomains=true`, IPv6, and a real uplink to the internet. palainp removed the check on the destination address from the anti-spoofing commit on purpose, and it was not tested.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
