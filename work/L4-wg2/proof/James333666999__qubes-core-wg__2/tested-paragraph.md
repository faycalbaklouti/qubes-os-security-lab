Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off): stock `bbcbd6f` and this PR (`a4e4b88`) built with `build.sh` from the same Tiny Core 17.x rootfs, each booted as a PVH gateway with real WireGuard servers upstream and Fedora 44 qubes downstream.

| Check | stock `bbcbd6f` | this PR |
|---|---|---|
| Crafted `DNS =` line, 5 UDP packets from a downstream qube | loaded; 10 cleartext copies on the uplink | `invalid IPv4 DNS`, 0 cleartext frames |
| Long-lived DNS socket across `qvpn use srv2` | `after_switch: FROM_VPN_DNS_1` | `after_switch: FROM_VPN_DNS_2` |
| Config with `DNS` = `Endpoint` | accepted, DNS dead | refused, DNS keeps working |
| `qmode=nat`, one downstream qube pings another | 3/3 replies | 0/3 |

Unchanged on both: DNS, TCP and UDP through the tunnel, 0 replies with `wg0` down, 0 IPv6 frames from the gateway. A config tar with symlink, hardlink and `../` entries is refused as a whole on this PR (stock extracts the absolute symlink; busybox already skips the rest). Not covered: a real VPN provider, the `qcwg-new.sh` dom0 flow, and `qvif` hotplug races (unit tests only). Full record: <PROOF_URL>
