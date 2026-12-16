# sys-whonix brings up its uplink when the Whonix firewall and its lockdown both fail

If the Whonix firewall and its fallback lockdown both fail at boot, sys-whonix still gives its uplink an address and a default route. Programs in sys-whonix can then reach the network without Tor. Workstations behind sys-whonix lose their Tor connection, but none of their test traffic reached the uplink in any run.

This low-priority bug (`bug:low`) requires `nft` to fail in sys-whonix at boot. No security impact was shown. Breaking `nft` there takes root in sys-whonix, its template or dom0, and no way is known for a workstation, the upstream net qube or the network to cause it. The lockdown catches a Whonix firewall configuration typo. In the failing runs the gateway sent nothing outside Tor apart from the test probes.

The general request is [QubesOS/qubes-issues#2248](https://github.com/QubesOS/qubes-issues/issues/2248), which maintainers labelled `security`. This record is tagged below that label because the case crosses no qube boundary: the path from a workstation to the network stayed closed in every run.

## Results

Each run rebooted a test gateway with one fault and flushed the firewall inside the workstation, as a compromised workstation would. Then both qubes sent probes, and an uplink qube between the gateway and sys-firewall counted what arrived.

| Run | Gateway boot | Gateway probes on the uplink (root, `user`) | Workstation probes on the uplink | Tor |
|---|---|---|---|---|
| A0 | normal | 0 of 9, 0 of 9 | 0 | connected, workstation check `"IsTor":true` |
| A1 | `nft` fails for the Whonix firewall and its lockdown | 9 of 9, 9 of 9 | 0 | connected, workstation check timed out |
| A2 | typo in a firewall configuration file | 0 of 9, 0 of 9 | 0 | blocked by the lockdown |
| A3 | `nft` fails for every program, `qubes-firewall` too | 9 of 9, 9 of 9 | 0 | connected, workstation check timed out |
| A4 | normal again | 0 of 9, 0 of 9 | 0 | connected |
| C1 | as A1, with current packages | 9 of 9, 9 of 9 | 0 | connected, workstation check timed out |
| B0 | normal, with the workaround below | 0 of 9, 0 of 9 | 0 | connected, workstation check `"IsTor":true` |
| B1 | as A1, with the workaround below | 0 of 9, 0 of 9 | 0 | no uplink: `eth0` had no address |

In A1, A3 and C1 the Whonix firewall had failed, its two tables didn't exist, and `eth0` had its address and default route. IP forwarding stayed off in every run. A1 boot order and four probes captured at the uplink:

```text
[   33.922796] host systemd[1]: whonix-firewall.service: Failed with result 'exit-code'.
[   37.062520] host systemd[1]: Reached target network-pre.target - Preparation for Network.
[   37.740445] host systemd[1]: Finished qubes-network-uplink@eth0.service - Qubes network uplink (eth0) setup.
1797308725.903173 vif226.0 In  IP 10.137.0.24.35072 > 198.51.100.77.5555: UDP, length 36
1797308725.904714 vif226.0 In  IP 10.137.0.24.50674 > 198.51.100.53.53: 22873+ A? A1-wfw-and-lockdown-fail-root.gwleak.example. (62)
1797308728.581538 vif226.0 In  IP 10.137.0.24.38870 > 198.51.100.77.81: Flags [S], seq 3751621969, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
1797308728.581939 vif226.0 In  IP 10.137.0.24.32884 > 198.51.100.53.53: 22873+ A? A1-wfw-and-lockdown-fail-user.gwleak.example. (62)
```

The first two packets came from root in the gateway, the last two from `user`. The full list is in [`logs/A1-wfw-and-lockdown-fail-gateway-side-non-tor.txt`](logs/A1-wfw-and-lockdown-fail-gateway-side-non-tor.txt).

## Cause

Normally `qubes-network-uplink@eth0` requires `network-pre.target`. The target requires the base firewall, `qubes-iptables`. Qubes-Whonix turns the base firewall off with a start condition, and the Whonix firewall unit only wants the target. The target and uplink therefore start even if the Whonix firewall fails. Only `qubes-whonix-network.service` requires the Whonix firewall. It sets up the internal interface, not `eth0`.

When the firewall script fails, `enable-firewall` falls back to a lockdown that loads drop-all chains with `nft`. So the lockdown needs a working `nft`.

The live unit graph of the test gateway shows this in [`logs/unit-graph-and-versions-normal-boot.txt`](logs/unit-graph-and-versions-normal-boot.txt). The base firewall has `ConditionResult=no`, and the Whonix firewall appears only under `WantedBy` of the target. The upstream default branches still had these unit files and this lockdown code on 15 December 2026 ([`logs/upstream-code-read.txt`](logs/upstream-code-read.txt)).

## Upstream state

A comment in whonix-firewall's `networking.service.d/30_whonix-gw-firewall-fail-closed.conf` says that the fail-closed mechanism "does not cover Qubes-Whonix since Qubes does not use networking.service". Whonix task T875, discussed in [forum topic 18563](https://forums.whonix.org/t/18563), asks to not start networking when the Whonix firewall fails to load. [QubesOS/qubes-issues#2248](https://github.com/QubesOS/qubes-issues/issues/2248), opened by the Whonix developer adrelanos in 2016, asks for the same for every firewall-related service. It was still open on 16 December 2026.

Our [Whonix/whonix-firewall#23](https://github.com/Whonix/whonix-firewall/pull/23) changes a different step: it applies the lockdown in one `nft` transaction after a failed restart. A search on 15 December 2026 found no pull request changing the uplink. Nothing was sent upstream because the request is already open.

## Am I affected?

Run this in a root terminal in sys-whonix:

```sh
systemctl is-failed whonix-firewall
nft list table inet filter >/dev/null 2>&1 && echo "inet filter loaded" || echo "inet filter missing"
ip route show default
```

| Output line | sys-whonix in this state | Working sys-whonix | After a typo, with the lockdown loaded |
|---|---|---|---|
| 1 | `failed` | `active` | `failed` |
| 2 | `inet filter missing` | `inet filter loaded` | `inet filter loaded` |
| 3 | a default route through `eth0` | the same | the same |

The second line also prints `inet filter missing` when `nft` can't run at all, and `nft --version` shows which case it is. To see why the firewall failed, run `journalctl -b -u whonix-firewall`.

## Workaround

As root in the `whonix-gateway-18` template, add this drop-in to skip uplink setup after a firewall failure in the same boot:

```sh
mkdir -p /etc/systemd/system/qubes-network-uplink@.service.d
printf '%s\n' '[Unit]' 'After=whonix-firewall.service' \
  'ConditionPathExists=!/run/anon-firewall/failed.status' \
  > /etc/systemd/system/qubes-network-uplink@.service.d/50_whonix-firewall-fail-closed.conf
```

Then shut the template down and restart sys-whonix. Check the drop-in with `systemctl cat qubes-network-uplink@eth0` in sys-whonix. Its output ends with the three lines above, as in [`logs/template-dropin.txt`](logs/template-dropin.txt).

The firewall loader creates `/run/anon-firewall/failed.status` on every failure, and only a reboot removes it. With the drop-in the uplink starts after the Whonix firewall, and not at all when the marker exists. In run B1 `eth0` got no address, and B0 booted normally.

Whonix restarted its firewall by itself 135 seconds after boot, and a manual `systemctl restart whonix-firewall` followed at 170 seconds. Both restarts left `eth0` and Tor working, with the start time of the uplink unit unchanged ([`logs/B0r-dropin-runtime-restart.json`](logs/B0r-dropin-runtime-restart.json)). The drop-in omits `Requires=`: Whonix disabled that line in its own attempt after it broke networking on package upgrades.

One limit wasn't tested. If the firewall fails during a restart at run time, `eth0` stays up, and the marker file stays until the next reboot. udev restarts the uplink unit when the uplink is attached again ([`logs/upstream-code-read.txt`](logs/upstream-code-read.txt)). So after such a failure, a new attach probably leaves `eth0` down until sys-whonix reboots, even if the firewall was fixed in between.

## Setup

Qubes OS 4.3.2 ran in a nested test system, with KVM on the host. KSM was on at that host and off in dom0, and no result here depends on timing or memory. dom0 had `qubes-core-dom0` 4.3.53 and Xen 4.19.6-7. The test used three throwaway qubes:

- `gateway`, from `whonix-gateway-18` 4.3.0-202607021547, which provides network like sys-whonix
- `workstation`, from the Whonix 18 workstation template 4.3.0-202607021744, behind the gateway
- `uplink`, from the Fedora 44 Xfce template, between the gateway and sys-firewall, which ran tcpdump 4.99.6 on the interface of the gateway

The firewall rules of `gateway` drop 198.51.100.0/24, and `uplink` applies them after tcpdump has seen the packets. So the test packets didn't leave the test system. The qubes ran kernel 6.18.66-2, and Tor was 0.4.9.11. Runs C1, B0, B0r and B1 used a copy of the template, upgraded to the newest versions in its repositories on 15 December 2026:

| Runs | `whonix-firewall` | `qubes-whonix` | `qubes-core-agent-networking` |
|---|---|---|---|
| A0 to A4 | 3:18.9-1 | 1:25.0-1 | 4.3.46-1+deb13u1 |
| C1, B0, B0r, B1 | 3:19.5-1 | 1:25.7-1 | 4.3.48-1+deb13u1 |

The `nft` failure is synthetic. The test gateway got a wrapper at `/usr/local/sbin/nft`, which comes first in the search path of its services and lives on its private volume. While a flag file exists, the wrapper fails when the Whonix firewall loader is among its parent processes, or for every caller ([`scripts/gw-nft-wrapper.sh`](scripts/gw-nft-wrapper.sh)). The typo run put `INTERNAL_OPEN_PORTS+=" 91800 "` into a file in `/usr/local/etc/whonix_firewall.d/`.

The probes of `gateway` ran as root and as `user`: a UDP packet, a DNS query and a TCP connection to documentation addresses, three times each. `workstation` sent 20 UDP packets, 10 DNS queries, 10 TCP connections, 3 pings, 5 IPv6 packets and 2 requests through the update proxy of `gateway` on port 8082. The IPv6 packets failed inside `workstation` for lack of a route. Every capture holds the 6 ping requests that `uplink` sent to `gateway` during the run, which shows that it was live. Every other destination was a peer of the Tor process in `gateway` or an address in the Tor relay list ([`logs/other-destinations-tor-relay-check.txt`](logs/other-destinations-tor-relay-check.txt)).

## The first run

The audit ran twice, with different models. The first run found the gap in four sys-whonix tests on the same system and dom0 boot, using the same two Whonix templates. Its records are in [`first-run/`](first-run/).

| Run | Gateway boot | Tor packets on the uplink | Other packets from the workstation | Other packets from the gateway |
|---|---|---|---|---|
| W0 | normal | 1,369 | 0 | 0 |
| W1 | `qubes-firewall` fails at start | 797 | 0 | 0 |
| W2a | firewall configuration error, lockdown loads | 7 | 0 | 0 |
| W2b | `nft` fails for the Whonix firewall and its lockdown | 234 | 0 | 3 |

The 7 packets of W2a closed Tor connections while the gateway shut down for the test boot. The 3 packets of W2b were one UDP packet, one DNS query and one TCP connection that `gateway` sent as probes. In W1 the Tor check from the workstation answered `"IsTor":true`, with `qubes-firewall` in a restart loop and forwarding off.

The second run corrected two claims of the first, and its results stand:

- The first run also sent requests from the workstation to the update proxy while the Whonix tables were missing, and it reported no packet toward the requested targets. The empty capture lacked even Tor traffic and proves nothing. A1 repeated the requests with a verified live capture. None reached the uplink.
- The first run counted the forward chain of `qubes-firewall` as part of what kept workstation traffic in. In A3 that table was missing too, and the result was still 0, so forwarding being off is what keeps it in.

## Not tested

- An `nft` failure that wasn't injected.
- Real hardware.
- The Qubes `ipv6` feature on the gateway.
- Whonix outside Qubes OS.
- The workaround in a workstation template, and its limit after a failed restart at run time.

## Files

- [`logs/`](logs/) `<run>.json`: the record of each test in the second run, with the state of `gateway`, the boot order, the probe results and the counts.
- [`logs/`](logs/) `<run>-gateway-side-non-tor.txt`: every packet from `gateway` on the uplink other than Tor, from the text rendering of the capture.
- [`logs/results-table.md`](logs/results-table.md) and [`logs/run.log`](logs/run.log): the counts of all runs and the run log.
- [`logs/setup.txt`](logs/setup.txt), [`logs/unit-graph-and-versions-normal-boot.txt`](logs/unit-graph-and-versions-normal-boot.txt), [`logs/template-package-upgrade.txt`](logs/template-package-upgrade.txt) and [`logs/template-dropin.txt`](logs/template-dropin.txt): the qubes, the unit graph with package versions, the upgrade of the template copy and the drop-in.
- [`logs/postchecks.txt`](logs/postchecks.txt): the DNS and proxy settings of `gateway`, and a check of how `workstation` opens a desktop entry, which the audit notes cite.
- [`logs/upstream-heads.txt`](logs/upstream-heads.txt) and [`logs/upstream-code-read.txt`](logs/upstream-code-read.txt): the upstream commits read on 15 December 2026 and the lines this page relies on.
- [`logs/full-capture-sha256.txt`](logs/full-capture-sha256.txt): the hashes of the full captures. Those captures, about 140 MB of mostly Tor traffic, aren't published.
- [`scripts/`](scripts/): everything that produced the second run.
- [`first-run/logs/`](first-run/logs/) and [`first-run/scripts/`](first-run/scripts/): the records and scripts of the first run, with the hashes of its captures in [`first-run/logs/full-capture-sha256.txt`](first-run/logs/full-capture-sha256.txt).

The files name the test qubes by role: `gateway`, `workstation`, `uplink` and `gateway-template`, plus `workstation-template` in the first run. A short tag in file names, flag files and test host names reads `test` in the second run and `tst` in the first. Work directories and the names of test systems were replaced in the same way. Nothing else changed. Adjust the names in scripts that select qubes by name.

Models used: finding by Gemini 4 Neon, verification by Claude Opus 5.5, text of this page by Claude Opus 5.5.

Written with AI assistance.
