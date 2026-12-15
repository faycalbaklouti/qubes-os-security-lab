Target: comment on https://github.com/tasket/Qubes-vpn-support/pull/71

On Qubes 4.2/4.3, current master doesn't always fail closed. If the VPN qube's template has no `iptables` binary, client traffic leaks for a few seconds at every boot, and this PR closes that window.

On such a template, every rule in `90_tunnel-restrict` fails with "iptables: not found". Qubes enables `ip_forward` when `qubes-network` starts. Nothing stops forwarding until `qubes-vpn-handler`'s `--check-firewall` gives up (about 4 seconds) and `--post-stop` turns it off. With `iptables-nft` installed, master fails closed instead (the VPN just doesn't work, #72).

I checked this in a network-namespace model of a Qubes 4.3 ProxyVM, using the stock Qubes nft rules and running the boot steps in order. I sent 3 pings and 3 UDP packets per address family from a client between the firewall step and the handler check:

| Code | Client packets out eth0 in cleartext (IPv4 / IPv6) |
|---|---|
| master `c1012e0`, no iptables | 6 / 6 |
| master `c1012e0`, iptables-nft | 0 / 0 |
| this PR `4141e94`, no iptables | 0 / 0 |

I only tested the boot window, not whether the VPN connects with this PR, and I didn't test it on a real Qubes VPN qube.

Written with AI assistance.
