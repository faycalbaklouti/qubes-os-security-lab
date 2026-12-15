Title: Drop client IPv6 traffic instead of leaking it

(Optional. The recommendation is the issue alone, with the diff inline. Use this only if the maintainer asks for a PR.)

When IPv6 is enabled on the VPN qube, IPv6 traffic from client qubes leaves `eth0` unencrypted. This happens before, during and after the VPN session, because only IPv4 is marked into the table-78 blackhole.

This marks IPv6 from `vif+` the same way and gives table 78 an IPv6 blackhole route. The tunnel only carries IPv4, so client IPv6 is always dropped. `off` removes both again.

I tested it in a network-namespace model of a Qubes 4.3 ProxyVM, with the stock Qubes nft rules and these scripts. The up and down scripts got OpenVPN-style variables; OpenVPN itself wasn't run.

| State | eth0 IPv6 leaked, before | after |
|---|---|---|
| tunnel not started | 6/6 | 0 |
| tunnel up | 6/6 | 0 |
| tunnel down | 6/6 | 0 |

IPv4 through the tunnel still works, and `on`/`off` still succeed with IPv6 disabled. I didn't test it on a real Qubes VPN qube.

Written with AI assistance.
