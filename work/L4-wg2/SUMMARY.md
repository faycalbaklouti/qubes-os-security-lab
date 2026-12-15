# L4-wg2: James333666999/qubes-core-wg#2 end-to-end proof (12 Dec 2026)

Status: FULL. Head a4e4b88 (re-read 20:45 UTC: unchanged, 0 comments, 0 reviews).

Images built on aws3 (Ubuntu 24.04, Tiny Core 17.x rootfs 4eff7d1c..., nft 1.0.9, wg 1.0.20210914, xen-blkfront from kernel 6.18.66-2):
stock bbcbd6f 513395a9...862a, PR a4e4b88 9fa43f04...da05. make test 48/48 on both.
Live run on perf3bm dom0 (Qubes 4.3.2, Xen 4.19.6, KSM 0, boot_id ef0697c8), under /root/e2e/LOCK, throwaway e2e-wg2-* qubes.

| Check | stock | PR #2 |
|---|---|---|
| T1 crafted DNS= (dup to uplink) | 10 cleartext SECRET frames on uplink; injected table survives qvpn use | refused, 0 |
| T2 conntrack across qvpn use | after_switch FROM_VPN_DNS_1 | FROM_VPN_DNS_2 |
| T3 DNS = Endpoint | DNS dead | refused, DNS works |
| T4 poisoned tar | absolute symlink extracted, nothing escaped (busybox skips ..) | whole archive refused, closed |
| T5 qmode=nat lateral ping | 3/3 | 0/3 |
| K wg0 down / R normal use / IPv6 | 0 replies / works / 0 | same |

Proof: tracker eff29ae proofs/James333666999__qubes-core-wg__2/README.md
Planned body: planned-body.md; judge manifest JUDGE-QUEUE/items/L4-wg2-core-wg-2-body.json.
Cleanup: e2e-wg2-* qubes, kernel dirs, console logs, images, tars, keys removed on perf3bm (dmsetup no suspended devices, only dom0 running); ~/l4wg2 removed on aws3. No dom0 RPM touched.
Note: issue #1 item 7 (symlink tar) is weaker than written: stock busybox tar already skips '..' symlinks / strips '../'.
