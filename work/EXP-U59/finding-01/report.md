# Qubes-Whonix brings up eth0 when the Whonix firewall fails without lockdown [bug:low]

A Whonix gateway qube on Qubes OS still configures its external network interface and default route when its firewall fails to load and cannot install lockdown rules. Gateway-local processes can then send clearnet traffic without filtering, and Tor still connects.

This is a fail-closed reliability bug rather than a Qubes OS security vulnerability. A compromised workstation qube cannot trigger the gateway boot failure. Even during the failure, zero workstation packets escape in the clear because IP forwarding stays off and the Qubes firewall forward chain drops everything.

## Cause

In `Whonix/qubes-whonix` (`a5f1775`, shipped `1:25.0-1`), the gateway network unit requires the Whonix firewall service so its internal dummy interface stays down on firewall failure. At the same time, its drop-in for `qubes-iptables.service` disables the base Qubes firewall.

On Qubes OS, the external interface is configured by `qubes-network-uplink@.service` via udev. That unit depends only on `network-pre.target` and does not require `whonix-firewall.service`. `Whonix/whonix-firewall` (`989ce72`, shipped `3:18.9-1`) already notes this gap in its `networking.service` drop-in, referencing Whonix forum topic 18563.

## Observed behavior

We tested a Whonix 18 gateway and workstation pair on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53, `whonix-firewall` 3:18.9-1, `qubes-whonix` 1:25.0-1, `qubes-core-agent-networking` 4.3.46-1+deb13u1) behind an uplink qube running `tcpdump`.

In steady state, the Tor check succeeded from the workstation (`IsTor: true`). The uplink captured 1,369 outbound Tor guard TCP packets and zero non-Tor packets, while gateway-local clearnet probes failed with `EPERM` or `ECONNREFUSED`.

When a config syntax error made `whonix-firewall.service` fail, `enable-firewall` ran `firewall_lockdown()` and loaded drop-all chains in `table inet filter`. The uplink saw zero post-boot packets from either the workstation or gateway-local probes.

When `nft` itself failed for the Whonix firewall loader, `firewall_lockdown()` also failed and left `table inet filter` absent. `qubes-whonix-network.service` stayed inactive, yet `qubes-network-uplink@eth0.service` ran and configured the external address and default route. Tor connected with 234 outbound TCP packets, and all three gateway-local clearnet probes reached the uplink:

```text
1797305530.607803 vif220.0 In  IP 10.137.0.24.57539 > 198.51.100.77.5555: UDP, length 23
1797305530.608669 vif220.0 In  IP 10.137.0.24.51107 > 198.51.100.53.53: 22873+ A? gwleak.example. (32)
1797305530.609048 vif220.0 In  IP 10.137.0.24.42034 > 198.51.100.77.80: Flags [S], seq 4157988519, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
```

During that same failure, a workstation with its own nftables flushed sent 61 rounds of clearnet UDP, TCP, DNS, and ICMP probes. Zero workstation packets reached the uplink. Direct workstation HTTP and CONNECT requests to the gateway's `tinyproxy` on port 8082 also produced zero clearnet packets because `tinyproxy` uses Tor on localhost and the gateway has no clearnet nameserver configured.

Raw captures, host boot IDs, and the internal patch specification are in `poc/` and `PATCH-SPEC.md`. Because this is a non-security fail-closed bug with a known upstream note, no upstream submission is queued.

Models used: finding and verification by Gemini 4 Neon.
Written with AI assistance.
