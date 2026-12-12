# End-to-end proof: James333666999/qubes-core-wg#2 (head `a4e4b88`)

PR #2 was tested on a bare-metal Qubes OS 4.3.2 host against stock `main` (`bbcbd6f`). Both gateway images were built the way the README describes, booted as PVH gateway qubes, and put through the same scripted scenario with real WireGuard and real packets.

The stock image copies downstream traffic out of the uplink in cleartext when it loads a crafted `DNS =` line. It also keeps a long-lived DNS flow on the old server after `qvpn use`, and loses DNS completely with a config whose `DNS` equals its `Endpoint`. The PR image refuses both bad configs, moves the flow to the new server, and stays fail-closed. Normal use (DNS, TCP and UDP through the tunnel, kill switch with `wg0` down) behaves the same on both images.

## Environment

| | |
|---|---|
| Host | bare-metal Qubes OS 4.3.2, `xen_version : 4.19.6` (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`, KSM off (`/sys/kernel/mm/ksm/run = 0`) |
| Gateway | PVH StandaloneVM, 256 MiB, no qrexec/gui, kernel `6.18.66-2.qubes.fc41` (`vmlinuz` + `modules.img` from dom0's `kernel-qubes-vm-6.18.66-2`), initramfs from this repo |
| Upstream qube | Fedora 44 AppVM, `provides_network`, two WireGuard servers (`wgs1` 198.51.100.10:51820, `wgs2` 198.51.100.20:51821), UDP/DNS responders on 10.99.1.1 / 10.99.2.1 / 10.99.9.9, HTTP on 10.99.9.9:8080, raw `AF_PACKET` capture of every frame from the gateway's MAC |
| Downstream | two Fedora 44 AppVMs with the gateway as `netvm` |
| Images | built on Ubuntu 24.04 from Tiny Core 17.x `rootfs64.gz` (`4eff7d1c…a6ae`), bundled `nft` 1.0.9 and `wg` 1.0.20210914, identical in both images |

| Image | Commit | SHA-256 |
|---|---|---|
| stock | `bbcbd6f54684937f37e69fe42f6bdd3d52eb4158` | `513395a9641e1feb18420c769a14cbbbd1cc7aef852d0f742ede1c84f612862a` |
| PR #2 | `a4e4b8844a99f2004e78c970c51b2ab4bdad188d` | `9fa43f04235e7c2d442eb48164f6bcd17439a16a6fc2fa131c3974e4edceda05` |

Configs are ProtonVPN-style files (comments, dual-stack `Address` and `AllowedIPs`). The stock gateway got the tar made by stock `mkvpn.sh`. PR #2's `mkvpn.sh` refuses the two bad configs, so the PR gateway got a hand-packed tar with the same four files to test the gateway side.

## Results

| Check | stock `bbcbd6f` | PR #2 `a4e4b88` |
|---|---|---|
| T1: crafted `DNS =` line with tabs and nft syntax, then 5 UDP packets from a downstream qube | loaded; `table ip cp` added; **10 cleartext copies** of the 5 packets on the uplink (two each, because the line lands in both DNS rules); the extra table survives `qvpn use srv1` | `invalid IPv4 DNS '…'`, old tunnel kept, 0 cleartext frames |
| T2: one UDP socket to 10.139.1.1:53 across `qvpn use srv2` | `after_switch: FROM_VPN_DNS_1` (old server's DNS) | `after_switch: FROM_VPN_DNS_2` |
| T3: config with `DNS` = `Endpoint` | accepted; downstream DNS gets no answer within 15 s | `DNS (198.51.100.10) cannot equal Endpoint (198.51.100.10)`, DNS keeps working on srv1 |
| T4: config tar with absolute symlink, `..` symlink, hardlink, `../` path | extracts `wg/evil.conf -> /etc/shadow` and lists `evil` as a config; busybox tar skipped or stripped the rest, nothing written outside `/run/vpn` | whole archive refused, no tunnel, kill switch loaded (fail-closed) |
| T5: `qmode=nat` (test mode), client pings the other downstream qube | 3/3 replies | 0/3; NAT to the uplink still works |
| K: `ifconfig wg0 down`, UDP/DNS/ping from downstream | 0 replies | 0 replies |
| R: DNS lookup, HTTP over TCP, UDP through the tunnel | all work | all work |
| Uplink capture, all frames from the gateway MAC | 74 frames, 0 IPv6, the only non-WireGuard frames are the 10 T1 copies | 49 frames, 0 IPv6, 0 non-WireGuard |

Boot order also changed as intended: the PR image logs `kill switch loaded` before `uplink eth0 …`; stock brings `eth0` up first.

Build side: PR `build.sh` refuses a `rootfs64.gz` with one byte appended (`build: SHA-256 mismatch`); stock builds it. `make test` passes on both commits (`48 passed, 0 failed`, `ALL TESTS PASSED`).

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

## How it was run

`raw/build.sh` builds both images; `raw/mkconfs.py` makes throwaway keys and the test configs; `raw/e2e.py setup`, `run stock`, `run pr2`, `cleanup` drive dom0. Each run used dom0's `/root/e2e/LOCK`. All throwaway qubes, kernel directories, images and keys were deleted afterwards; no dom0 package was changed.

Files: `raw/build.log`, `raw/unit.log`, `raw/run-stock.log`, `raw/run-pr2.log`, `raw/setup.log`, `raw/cleanup.log`, `raw/gw-console-last-pr2-nat.log` (full console of the last gateway boot), `raw/confs/` (the test configs, keys redacted). `raw/superseded/` keeps two earlier stock runs that were replaced: the first used a fixed DNS name that the client's resolver cache answered, the second hit a script timeout in T3.

## Not covered

- No real VPN provider or internet: servers, endpoints and DNS are lab stand-ins on the upstream qube.
- `qcwg-new.sh` (dom0 helper) and the `qvif.c`/`qlink.c` race fixes ran only in `make test`, not in a live hotplug stress test.
- `mkvpn.sh` ran on Ubuntu 24.04, not in a Debian qube. Hostname endpoints were not tested.
- The PR's tar check refuses the whole archive when one entry is bad, so a single odd file blocks every config. That is fail-closed by design, but it is a behaviour change worth knowing.
