# Community audit: `James333666999/qubes-core-wg` (WireGuard gateway qube)

A crafted `DNS =` line in a WireGuard `.conf` file can inject its own nftables rules into the `qubes-core-wg` gateway. In a network-namespace lab that injection copied downstream traffic out of the uplink in cleartext while the tunnel looked healthy. On bare-metal Xen ([`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt)) the unpatched gateway accepted and loaded the injected rule, and the patched one refused it.

That is the only finding with a demonstrated security effect. The other findings are reliability bugs or hardening. On real Xen hardware neither the unpatched nor the patched gateway was seen sending any IPv6 frame or any non-WireGuard IPv4 frame on its uplink.

A later bare-metal run ([`Trace 63`](../traces/63-baremetal-qcwg-v2-raw-mac-ipv6-attribution.txt)) logged the source MAC of every frame on the gateway's uplink. All 8 IPv6 frames came from the upstream qube, none from the gateway. The same run showed the v2 image refusing the injected `DNS =` line on real Xen.

`qubes-core-wg` is a third-party project (version `0.1.0-alpha`, audited commit `bbcbd6f`). It is not part of Qubes OS, so nothing here is a Qubes security bulletin. The findings were reported upstream in [`James333666999/qubes-core-wg#1`](https://github.com/James333666999/qubes-core-wg/issues/1). The attacker for the main finding is whoever writes the `.conf` file you import, for example a VPN provider's config generator or a config file someone shared with you.

## Who is affected

You are affected if you run a `qubes-core-wg` gateway built from `bbcbd6f` or earlier and you import `.conf` files you didn't write or read yourself. If you only import configs you generated and checked by hand, the injection needs you to attack yourself.

## Findings

| # | What breaks | Security effect | How it was proven | Fixed in v2 patch |
|---|---|---|---|---|
| 1 | `DNS =` is stripped of spaces only, then pasted unquoted into the nft ruleset. Tabs and `;` pass, so a config can add nft rules. | Yes. Injected `dup` rule sent cleartext copies of downstream traffic out of the uplink: 24 of 36 uplink packets. | Network namespaces with real WireGuard, nft and tcpdump: leak before, 0 after. Bare-metal Xen: rule loaded before, `invalid IPv4 DNS` after ([`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt), PRE-3 / POST-3). | Yes |
| 2 | After `qvpn use NAME`, a long-lived DNS socket keeps going to the old server until conntrack is flushed. | No. Traffic stays inside the tunnel. | Bare-metal Xen: `after_switch: FROM_VPN_DNS_1` before, `FROM_VPN_DNS_2` after ([`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt), PRE-2 / POST-2). | Yes |
| 3 | A config whose `DNS` equals the endpoint or the gateway address breaks DNS. | No. The port-53 case only reaches the VPN server itself. | Namespace lab and static check. | Yes |
| 4 | `qmode=nat` (documented as testing only) has no forward or input filtering, so downstream qubes can reach each other. | Hardening for a test mode. | Namespace lab: lateral and spoofed traffic answered before, no answer after. | Yes |
| 5 | `qvif` mishandles XenStore states 7 and 8, an IPv6 `ip` value, and a fast detach and re-attach of the same vif. | No. The bad IPv4 string is rejected by `route`. | ASan/UBSan build against a fake XenStore. On bare metal a client `xen-netfront` reload recovered on both builds, so the stuck case did not reproduce there. | Yes |
| 6 | `qvif-down` can race `qvpn` and re-add a removed vif to the allowed set. | None shown. The vif no longer exists. | Namespace lab. The lock is kept as harmless. | Yes |
| 7 | `rootfs64.gz` isn't hash-pinned, the config tar isn't validated, and the dom0 helper's size bound can be bypassed. | Hardening. dom0 writes the config disk, and the work qube already provides the scripts and keys. | Static checks and chroot tests. Bare-metal Xen: the v2 image refused a tar with a symlink entry and stayed closed ([`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt), last section). | Yes |
| 8 | Downstream qubes can send DNS to resolvers other than the VPN's. | No. Those queries leave through `wg0`. | Bare-metal hit log: source `10.99.0.2` (the tunnel address). | Reverted on purpose in v2 |

Finding 8 needs a note. An earlier version of the patch (v1) forced every port-53 packet to the VPN DNS and dropped port 853. That broke DNS-over-TLS and local resolvers in downstream qubes for no security gain. The responder label `LEAKED_TO_EXTERNAL_8888` in [`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt) is the lab's name for that responder. It is not a leak outside the tunnel.

## Hardware leak test answers

These come from [`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt). The host is bare-metal Qubes OS 4.3.2 with `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41` and the `6.18.64-1` VM kernel. The gateway is a PVH StandaloneVM booting the project's Tiny Core initramfs.

| Question | Unpatched `bbcbd6f` | Patched |
|---|---|---|
| Does a crafted `DNS =` line get into the live nft ruleset? | Yes, `qvpn use inj` loads it | No, `qvpn parse inj` prints `invalid IPv4 DNS` and the old tunnel stays up |
| Non-WireGuard frames from the gateway on the uplink | None in the printed capture excerpt (WireGuard and ARP only). The pre-fix run didn't print a filtered total. | 0, including while the endpoint was removed and `wg0` was taken down under a UDP, ICMP and IPv6 flood |
| IPv6 frames from the gateway | None seen | None seen |
| Hits on the `8.8.8.8:53` responder outside the tunnel | 0 (the one hit came from the tunnel address) | 0 |

The one IPv6 frame in the pre-fix capture is `fe80::fcff:ffff:feff:ffff -> ff02::2`. That is a router solicitation from MAC `fe:ff:ff:ff:ff:ff`, which Xen netback gives the backend `vifN.0` interface in the upstream qube. It is the upstream qube's own frame, not the gateway's. The v2 boot check in Trace 60 also counted `1 IPV6_LEAK` without printing the raw frame.

[`Trace 63`](../traces/63-baremetal-qcwg-v2-raw-mac-ipv6-attribution.txt) settles that for the v2 image. A raw `AF_PACKET` sniffer in the upstream qube started before the gateway booted, so it saw the `vif` from the moment it was created, and it printed every frame with its source MAC.

| Frames on the gateway's uplink `vif` (v2 image) | Count |
|---|---|
| All frames | 29 |
| IPv6 frames | 8 |
| IPv6 frames from the gateway's MAC `00:16:3e:5e:6c:00` | 0 |
| IPv6 frames from the upstream backend MAC `fe:ff:ff:ff:ff:ff` (MLDv2, DAD, router solicitation) | 8 |
| Frames from the gateway's MAC | 12 (1 ARP request, 11 WireGuard) |
| Cleartext non-ARP, non-WireGuard frames from the gateway | 0 |

Inside the gateway, `disable_ipv6` was `1` for `all`, `default` and `eth0`.

## Am I affected?

Run this in the qube where you keep your `.conf` files, before running `mkvpn.sh`. It flags any `DNS` line that isn't a plain comma-separated list of IPv4 addresses. Tabs, `;` and comments all count as suspicious.

```sh
for f in *.conf; do
  awk -F= 'tolower($1) ~ /^[[:space:]]*dns[[:space:]]*$/ {
      v = $0; sub(/^[^=]*=/, "", v); gsub(/[ \r]/, "", v)
      if (v !~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(,[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)*$/) {
          printf "%s:%d: suspicious DNS line: %s\n", FILENAME, FNR, $0; bad = 1 } }
      END { exit bad }' "$f" && echo "$f: DNS line looks like plain IPv4" || echo "$f: DO NOT IMPORT until you have read this line"
done
```

Expected output on a lab test set (one normal config, one with two resolvers, one with the injection):

```text
good.conf: DNS line looks like plain IPv4
inj.conf:3: suspicious DNS line: DNS = 10.99.1.1;	iifname	"vif*"	counter	accept;	#
inj.conf: DO NOT IMPORT until you have read this line
two.conf: DNS line looks like plain IPv4
```

To check a gateway that is already running, open its console and list the DNS chain:

```sh
nft list chain inet qvpn dns
```

On an unaffected gateway the chain only has the `dnat` rules for `10.139.1.1` and `10.139.1.2`. Any `accept`, `dup`, `jump` or extra chain there came from a config file.

## Workaround

Until you rebuild with the patch, only import `.conf` files that pass the check above. Remove any `DNS` line you can't explain and write it again as `DNS = a.b.c.d`. Then re-run `mkvpn.sh` and restart the gateway.

## Fix

[`04-qubes-core-wg-hardening-v2.diff`](../patches/verified/baremetal-and-community-20261211/04-qubes-core-wg-hardening-v2.diff) applies to `bbcbd6f` (`git apply --check` passes on a clean checkout). SHA-256 `e210fb02d727616a2c8f4594fffada5530debad3ee6f69dff1d85934a441e16d`. The v2 initramfs built from it for kernel `6.18.64-1.qubes.fc41.x86_64` has SHA-256 `6b4354659ef97c0f9a917e1429032bdd777ab132cc59e317b531384ae8fc4d29`.

The patch validates every `.conf` field in one `awk` pass before the active ruleset is touched. It also recreates `wg0` and flushes conntrack on every switch, adds forward and input filtering to `qmode=nat`, pins the `rootfs64.gz` hash, validates the config tar, and fixes the `qvif` state handling. Compared with v1, it fixes three bugs in v1 itself:

| v1 bug | Effect | v2 |
|---|---|---|
| The tar check's `awk` `exit 1` was overwritten by its `END` block | Symlinks, hard links and `../` paths after a good entry were accepted | Refused |
| `[ "$size" -gt 1048576 ]` fails on values above 2^63, and failure counted as "not too big" | `SIZE 99999999999999999999` passed | Refused; cap is the real volume size |
| Forced DNS redirect and port-853 drop | Broke DoT and local resolvers | Reverted |

v2 also fixes an older `qvif` bug: a vif detached and re-attached while `qvif` is busy never got `hotplug-status`, so netback waited forever.

## Verify after patching

In the gateway console, with the injected test config from above imported:

```sh
qvpn parse inj
```

Expected, as printed by the hardened image in [`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt): `qvpn: /run/vpn/wg/inj.conf: invalid IPv4 DNS '10.99.1.1;iifname"vif*"counteraccept;'`. v2 uses the same parser and message. Then `qvpn status` still shows the previous config with a recent handshake, and `nft list chain inet qvpn dns` shows only the `dnat` rules.

## What was tested and what wasn't

| Evidence | Scope |
|---|---|
| Bare-metal Xen 4.19.6 ([`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt)) | Unpatched vs v1 image: injection, DNS paths, config switch, netfront reload, kill switch with uplink capture. v2 image: boot, poisoned-tar refusal, DNS through the tunnel, uplink capture. |
| Bare-metal Xen 4.19.6 ([`Trace 63`](../traces/63-baremetal-qcwg-v2-raw-mac-ipv6-attribution.txt)) | v2 image only: raw-frame MAC attribution on the uplink, poisoned-tar refusal, Qubes DNS and custom `8.8.8.8:53` inside `wg0`, DNS socket moving to the new server on `qvpn use srv2`, injected `DNS =` refused, 0 replies with `wg0` down. |
| Network namespaces on the lab host | Real WireGuard, nft 1.1.3, conntrack and tcpdump. The gateway side ran inside the v2 image chroot with Tiny Core busybox. Includes the 24-of-36 cleartext leak before the fix. |
| ASan/UBSan | `qvif.c` and `qlink.c` with gcc and clang `-Wall -Wextra -Werror -fsanitize=address,undefined` against a fake XenStore. 0 reports. |
| Upstream test suite | `tests/run.sh` on v2: `ALL TESTS PASSED`, 48 of 48. |

The full bare-metal pre/post matrix ran on the v1 image. v2 changes three files over v1 (+23/-16 lines). On bare metal, v2 was checked in Traces 60 and 63: boot, tar refusal, DNS, the config switch, the kill switch and the injection refusal. Trace 63 has no pre-fix half. The cleartext copy leak itself was shown in the namespace lab only. On bare metal the unpatched gateway is shown loading the injected rule, not packets leaving.
