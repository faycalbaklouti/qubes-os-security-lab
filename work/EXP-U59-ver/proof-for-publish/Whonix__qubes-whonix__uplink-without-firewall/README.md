# sys-whonix configures its uplink even when the Whonix firewall and its lockdown both fail [bug:low]

When the Whonix firewall can't load at boot and its fallback lockdown can't load either, sys-whonix still gives eth0 its address and default route. Programs running in sys-whonix itself then reach the network without Tor, as root and as `user`.

Workstations behind sys-whonix are not affected. None of their traffic left sys-whonix in any run, even with their own firewall flushed and with qubes-firewall broken as well. Their Tor check through the gateway's usual SOCKS address timed out. Nothing outside sys-whonix can make its firewall fail, and the test gateway sent no traffic outside Tor during the failure other than our probes. So this is a fail-closed gap, not a security issue under the Qubes threat model. It needs `nft` itself to fail inside sys-whonix at boot. A typo in the firewall configuration is caught by the lockdown.

## Cause

In a normal qube, the uplink unit `qubes-network-uplink@eth0` requires `network-pre.target`. That target in turn requires the base firewall, `qubes-iptables`. Qubes-Whonix turns the base firewall off with a condition, and the Whonix firewall unit only wants `network-pre.target`. So when the Whonix firewall fails, the target is still reached and the uplink comes up. Only `qubes-whonix-network.service` requires the Whonix firewall, and it just sets up the internal dummy interface.

The fallback is the lockdown in `enable-firewall`, which loads drop-all chains with `nft`. It covers every failure except a broken `nft`.

Upstream already knows about the gap. The comment in whonix-firewall's `networking.service.d/30_whonix-gw-firewall-fail-closed.conf` says the fail-closed mechanism "does not cover Qubes-Whonix since Qubes does not use networking.service". Whonix task T875 ([forum topic 18563](https://forums.whonix.org/t/18563)) asks to "not start networking if whonix-firewall.service fails to load". [qubes-issues#2248](https://github.com/QubesOS/qubes-issues/issues/2248) asks the same for every firewall-related service.

## Results

Each run rebooted the test gateway with one fault and flushed the workstation's own firewall, as a compromised workstation would. Then it counted what reached the uplink qube between the gateway and sys-firewall.

| Run | Gateway boot | Gateway's own probes on the uplink (root, `user`) | Workstation probes on the uplink | Tor on the gateway |
|---|---|---|---|---|
| A0 | normal | 0 of 9, 0 of 9 | 0 | connected; workstation check `"IsTor":true` |
| A1 | `nft` fails for the Whonix firewall and its lockdown | 9 of 9, 9 of 9 | 0 | connected; workstation check timed out |
| A2 | typo in the firewall configuration, lockdown loads | 0, 0 | 0 | blocked |
| A3 | `nft` fails for every caller, qubes-firewall included | 9 of 9, 9 of 9 | 0 | connected; workstation check timed out |
| A4 | normal again | 0, 0 | 0 | connected |
| C1 | as A1, with current packages | 9 of 9, 9 of 9 | 0 | connected; workstation check timed out |
| B0 | normal, with the workaround below | 0, 0 | 0 | connected; workstation check `"IsTor":true` |
| B1 | as A1, with the workaround below | 0, 0 | 0 | not connected; eth0 had no address |

In A1, A3 and C1, eth0 had its address and default route, and IP forwarding stayed off. Neither Whonix firewall table existed. The boot order in A1 shows the uplink coming up after the failure:

```
[   33.922796] host systemd[1]: whonix-firewall.service: Failed with result 'exit-code'.
[   37.062520] host systemd[1]: Reached target network-pre.target - Preparation for Network.
[   37.740445] host systemd[1]: Finished qubes-network-uplink@eth0.service - Qubes network uplink (eth0) setup.
1797308725.903173 vif226.0 In  IP 10.137.0.24.35072 > 198.51.100.77.5555: UDP, length 36
1797308728.581939 vif226.0 In  IP 10.137.0.24.32884 > 198.51.100.53.53: 22873+ A? A1-wfw-and-lockdown-fail-user.gwleak.example. (62)
```

The last two lines are a UDP probe from root and a DNS query from `user` in the gateway, seen on the uplink.

## Check a sys-whonix

Run this in a root terminal in sys-whonix:

```sh
systemctl is-failed whonix-firewall
nft list table inet filter >/dev/null 2>&1 && echo "inet filter loaded" || echo "inet filter missing"
ip route show default
```

The state described here is `failed`, then `inet filter missing`, then a default route via eth0. Shut sys-whonix down and read `journalctl -b -u whonix-firewall` on its next boot.

## Workaround

In the `whonix-gateway-18` template, as root, add a drop-in that skips the uplink when the Whonix firewall failed earlier in the same boot:

```sh
mkdir -p /etc/systemd/system/qubes-network-uplink@.service.d
printf '%s\n' '[Unit]' 'After=whonix-firewall.service' \
  'ConditionPathExists=!/run/anon-firewall/failed.status' \
  > /etc/systemd/system/qubes-network-uplink@.service.d/50_whonix-firewall-fail-closed.conf
```

Then shut the template down and restart sys-whonix. The firewall loader creates `/run/anon-firewall/failed.status` whenever the firewall fails, so the uplink is skipped and eth0 gets no address (run B1). A normal boot is unchanged (B0). Whonix restarts its firewall once sdwdate has the time, and a manual `systemctl restart whonix-firewall` does the same. Both left eth0 and Tor up, because the drop-in adds no `Requires=`. Only a reboot removes the marker. So if the firewall fails on a restart and you fix it, eth0 stays up, but it won't come back after an uplink re-attach until sys-whonix reboots.

## How it was tested

Qubes OS 4.3.2 ran in a nested test system with KSM on in the host. No result here depends on timing or memory. The test used three throwaway qubes:

- a gateway from `whonix-gateway-18` that provides network, like sys-whonix
- a workstation from `whonix-workstation-18` behind it
- an uplink qube from `fedora-44-xfce` between the gateway and sys-firewall, which ran `tcpdump` on the gateway's interface

The uplink dropped traffic to 198.51.100.0/24 after `tcpdump` had seen it, so the test packets stayed in. Tor was 0.4.9.11. The C and B runs used a copy of the template with the newest versions in its repositories on 15 Dec:

| Runs | `whonix-firewall` | `qubes-whonix` | `qubes-core-agent-networking` |
|---|---|---|---|
| A0 to A4 | 3:18.9-1 | 1:25.0-1 | 4.3.46-1+deb13u1 |
| C1, B0, B1 | 3:19.5-1 | 1:25.7-1 | 4.3.48-1+deb13u1 |

The `nft` failure is synthetic. The gateway got a wrapper at `/usr/local/sbin/nft`, which comes first in the services' `PATH` and lives on the private volume. While a flag file exists, the wrapper fails for callers whose process tree includes the Whonix firewall loader, or for every caller. The typo run put `INTERNAL_OPEN_PORTS+=" 91800 "` in `/usr/local/etc/whonix_firewall.d/`.

The gateway's probes, as root and as `user`, were a UDP packet, a DNS query and a TCP connection to TEST-NET addresses, three times each. The workstation sent 20 UDP packets, 10 DNS queries, 10 TCP connections, 3 pings, 5 IPv6 packets and 2 requests through the gateway's update proxy on port 8082. The IPv6 packets were refused locally, for lack of a route. Every capture shows the 6 ping requests the uplink sent to the gateway. Every other destination was a connection of the Tor process in the gateway or a relay in the Tor relay list.

Not tested: a natural `nft` failure, real hardware, the Qubes `ipv6` feature, Non-Qubes-Whonix, and the workaround on a workstation template.

The `logs/` folder has:

- one record per run, `<run>.json`
- the gateway-side packets other than Tor, as text and as a capture
- the live unit graph with package versions, the template's package upgrade, the drop-in, and the result table

The `scripts/` folder has everything that produced them. Test qubes are named by role. The full captures stay with the audit records, and their hashes are in `logs/full-capture-sha256.txt`.

Models used: finding by Gemini 4 Neon, verification and text by Claude Opus 5.5.
Written with AI assistance.
