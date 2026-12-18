# qubes-core-wg#2: crafted VPN configs on the stock gateway, and the merged fix (head `a4e4b88`)

With the stock qubes-core-wg gateway, a VPN config with a crafted DNS line made the gateway copy traffic from downstream qubes to the uplink in cleartext. The stock image also kept a long-lived DNS flow on the old server after a server switch. A config whose DNS server equals its endpoint left downstream DNS without an answer. The image of the pull request refused both bad configs and kept the old tunnel, moved the flow to the new server, and kept normal use working.

Both images were built the way the qubes-core-wg README describes and booted as PVH gateway qubes on bare-metal Qubes OS 4.3.2, against stock `main` (`bbcbd6f`). Each went through the same scripted scenario with real WireGuard and real packets. The full output is in [`raw/run-stock.log`](raw/run-stock.log) and [`raw/run-pr2.log`](raw/run-pr2.log).

Pull request: [James333666999/qubes-core-wg#2](https://github.com/James333666999/qubes-core-wg/pull/2), merged on 14 December 2026 at head `a4e4b88`, the head tested here. Its issue, [James333666999/qubes-core-wg#1](https://github.com/James333666999/qubes-core-wg/issues/1), was closed as completed the same day.

## Result

| Check | stock `bbcbd6f` | PR #2 `a4e4b88` |
|---|---|---|
| T1: crafted `DNS =` line with tabs and nft syntax, then 5 UDP packets from a downstream qube | loaded, **10 cleartext copies** on the uplink | refused, old tunnel kept, 0 cleartext frames |
| T2: one UDP socket to 10.139.1.1:53 across `qvpn use srv2` | answers from the DNS of the old server | answers from the DNS of the new server |
| T3: config with `DNS` = `Endpoint` | accepted, no DNS answer within 15 s | refused, DNS keeps working on srv1 |
| T4: config tar with an absolute symlink, a `..` symlink, a hardlink and a `../` path | `evil` listed as a config | whole archive refused, no tunnel, kill switch loaded |
| T5: `qmode=nat` (test mode), client pings the other downstream qube | 3/3 replies | 0/3, NAT to the uplink still works |
| K: `ifconfig wg0 down`, UDP, DNS and ping from downstream | 0 replies | 0 replies |
| R: normal DNS, TCP and UDP through the tunnel | all work | all work |
| Uplink capture, all frames from the gateway MAC | 74 frames, 0 IPv6 | 49 frames, 0 IPv6 |

"Fail-closed" means two things here. For a refused config the PR gateway kept the old tunnel, and for a refused archive it started no tunnel and loaded only the kill switch.

What each check showed in detail:

- T1, stock: the config loaded, `table ip cp` was added, and the 5 packets left on the uplink in cleartext twice each. The line lands in both DNS rules, so there are 10 copies. The extra table survived `qvpn use srv1`.
- T1, PR #2: qvpn printed `invalid IPv4 DNS '…'`.
- T2: stock printed `after_switch: FROM_VPN_DNS_1`, the answer of the old server. PR #2 printed `after_switch: FROM_VPN_DNS_2`.
- T3: stock accepted the config, and downstream DNS got no answer within 15 s. PR #2 printed `DNS (198.51.100.10) cannot equal Endpoint (198.51.100.10)`.
- T4: stock extracted `wg/evil.conf -> /etc/shadow` and listed `evil` as a config. Its busybox tar skipped or stripped the other entries, and nothing was written outside `/run/vpn`.
- Uplink capture: on stock the only frames other than ARP and WireGuard are the 10 copies from T1. On PR #2 there are none.

The PR image logs `kill switch loaded` before `uplink eth0 …`, and stock brings the uplink up first.

On the build side, the PR `build.sh` refuses a Tiny Core image with one byte appended and prints `build: SHA-256 mismatch`. The stock `build.sh` builds an image from the same file after a gzip warning. `make test` passes on both commits, with `48 passed, 0 failed`. Both runs end with `ALL TESTS PASSED`.

## Decisive lines

Stock, T1:

```text
$ [gateway console] qvpn status; nft list tables
killsw : loaded
table inet qvpn
table ip cp
frames from the gateway MAC on the uplink during T1: 19; with SECRET payload in cleartext: 10
  #0053 vif355.0 src=00:16:3e:5e:6c:00 IPv4 UDP 10.137.0.62:38836 -> 10.99.9.9:9999 payload=b'SECRET-0-cleartext?'
  #0054 vif355.0 src=00:16:3e:5e:6c:00 IPv4 UDP 10.137.0.62:38836 -> 10.99.9.9:9999 payload=b'SECRET-0-cleartext?'
```

PR #2, T1:

```text
qvpn: /run/vpn/wg/inj.conf: invalid IPv4 DNS '10.99.1.1;};};flushchaininetqvpnoutput;...'
frames from the gateway MAC on the uplink during T1: 5; with SECRET payload in cleartext: 0
```

T2: stock `after_switch: FROM_VPN_DNS_1`, PR `after_switch: FROM_VPN_DNS_2`.

## Environment

- Host: bare-metal Qubes OS 4.3.2 with `xen_version : 4.19.6`, from `xen-hypervisor-4.19.6-7.fc41`. The dom0 package is `qubes-core-dom0-4.3.53-1.fc41`. KSM was off (`/sys/kernel/mm/ksm/run = 0`), and no result here is a timing or memory figure.
- Gateway: a PVH StandaloneVM with 256 MiB, no qrexec and no GUI, and kernel `6.18.66-2.qubes.fc41`. Its `vmlinuz` and `modules.img` came from the matching dom0 kernel package. That package is `kernel-qubes-vm-6.18.66-2`. Its initramfs was the qubes-core-wg gateway image of the commit under test.
- Upstream qube: a Fedora 44 AppVM with `provides_network`. It ran two WireGuard servers, `wgs1` on 198.51.100.10:51820 and `wgs2` on 198.51.100.20:51821. It also ran UDP and DNS responders on 10.99.1.1, 10.99.2.1 and 10.99.9.9, and HTTP on 10.99.9.9:8080. A raw `AF_PACKET` capture recorded every frame from the MAC of the gateway.
- Downstream: two Fedora 44 AppVMs with the gateway as `netvm`.
- Images: built on Ubuntu 24.04 from the Tiny Core 17.x `rootfs64.gz`, SHA-256 `4eff7d1c…a6ae`. Both images bundle the same `nft` 1.0.9 and `wg` 1.0.20210914.

The stock image is commit `bbcbd6f54684937f37e69fe42f6bdd3d52eb4158`, and the PR #2 image is commit `a4e4b8844a99f2004e78c970c51b2ab4bdad188d`. Their SHA-256 values, from [`raw/SHA256SUMS`](raw/SHA256SUMS):

```text
9fa43f04235e7c2d442eb48164f6bcd17439a16a6fc2fa131c3974e4edceda05  initramfs-pr2.gz
513395a9641e1feb18420c769a14cbbbd1cc7aef852d0f742ede1c84f612862a  initramfs-stock.gz
```

The configs are ProtonVPN-style files, with comments and dual-stack `Address` and `AllowedIPs`. The stock gateway got the tar made by stock `mkvpn.sh`. The `mkvpn.sh` of PR #2 refuses the two bad configs, so the PR gateway got a hand-packed tar with the same four files, to test the gateway side.

## How it was run

1. [`raw/build.sh`](raw/build.sh) builds both images.
2. [`raw/mkconfs.py`](raw/mkconfs.py) makes throwaway keys and the test configs.
3. [`raw/e2e.py`](raw/e2e.py) drives dom0, starting with `raw/e2e.py setup`.
4. Its steps `run stock` and `run pr2` boot and test each image.
5. Its step `cleanup` removes the test qubes.

All throwaway qubes, kernel directories, images and keys were deleted afterwards, and no dom0 package was changed.

## Not covered

- A real VPN provider or the internet. The servers, endpoints and DNS are lab stand-ins on the upstream qube.
- A live hotplug stress test. The dom0 helper `qcwg-new.sh` ran only in `make test`. The race fixes in `qvif.c` and `qlink.c` were tested the same way.
- `mkvpn.sh` in a Debian qube. It ran on Ubuntu 24.04. Hostname endpoints were not tested.
- The PR deliberately rejects the whole archive if one entry is invalid, blocking every config in it.

## Files

- [`raw/run-stock.log`](raw/run-stock.log) and [`raw/run-pr2.log`](raw/run-pr2.log): the two runs.
- [`raw/build.log`](raw/build.log): both builds and the tampered-rootfs check.
- [`raw/unit.log`](raw/unit.log): `make test` on both commits.
- [`raw/setup.log`](raw/setup.log) and [`raw/cleanup.log`](raw/cleanup.log): the setup and the cleanup of the test qubes.
- [`raw/gw-console-last-pr2-nat.log`](raw/gw-console-last-pr2-nat.log): the full console of the last gateway boot.
- [`raw/confs/`](raw/confs/): the test configs, with keys redacted.
- [`raw/superseded/`](raw/superseded/): two earlier stock runs that were replaced. The first used a fixed DNS name that the resolver cache of the client answered, and the second hit a script timeout in T3.

Models used: tests by a model that no record names, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
