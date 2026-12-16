A net qube forwards new connections from its uplink to any interface that isn't a vif. That includes a VPN tunnel, a second NIC, a container bridge, and in sys-net, traffic between wired Ethernet and Wi-Fi. The forward chain of the qubes table has policy accept and drops only traffic towards vifs. qubes-firewall accepts everything that doesn't come from a vif, so nothing else stops it.

This change sets the policy of that chain to drop, for IPv4 and IPv6. After the existing rules, the chain accepts new connections only from downstream qubes (group 2), from interfaces that NetworkManager shares (group 3), and from bridges in group 0 such as Docker, Podman or libvirt. qubes-nmhook puts an interface in group 3 while its applied connection shares IPv4 or IPv6. It moves the interface back to group 0 when sharing stops or the device goes down. The hook reads the applied connection over D-Bus, because `nmcli device modify` changes it without changing the profile. It never touches the uplink or vifs.

After this change, forwarding an incoming connection from the uplink to another interface needs a rule in the custom-forward chain. A published container port is one example. A bridge in group 0 is still accepted whatever it is used for, because nftables can't tell a container bridge from a bridge over a NIC.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2, with v4.3.48 plus this commit installed in a throwaway clone of fedora-44-xfce. I compared it with the official 4.3.48-1.fc44 package and a control build of v4.3.48. A throwaway net qube got emulated interfaces: an uplink, a tunnel-like interface, a second NIC and a bridge with a container. Without the commit, pings from the uplink to each of the three got 4/4 replies, and with it they got 0/4. Forwarding from the bridge and from a downstream qube to the uplink still worked, and so did an explicit custom-forward rule and a client of a NetworkManager shared connection. That interface moved between group 3 and group 0 as I switched sharing on and off with nmcli. `./run-tests` and the CI shellcheck check pass. I didn't test Debian templates, a real Docker daemon, a real Wi-Fi hotspot or IPv6 traffic. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Official package:
```
uplink isp0 -> inner interface 10.200.0.2:              4 received
uplink isp0 -> second NIC 198.51.100.2:                 4 received
uplink isp0 -> bridge 10.88.0.2:                        4 received
```
With the commit:
```
		type filter hook forward priority filter; policy drop;
uplink isp0 -> inner interface 10.200.0.2:              0 received
uplink isp0 -> second NIC 198.51.100.2:                 0 received
uplink isp0 -> bridge 10.88.0.2:                        0 received
```
With the commit, forwarding that keeps working:
```
bridge 10.88.0.2 -> uplink 192.0.2.2:                   4 received
downstream qube -> uplink 192.0.2.2:                    4 received
uplink -> 10.200.0.2 with a custom-forward rule:        4 received
hs0 group after up (shared): 3
hotspot client 10.42.9.2 -> uplink 192.0.2.2:           4 received
hs0 group after nmcli device modify to method disabled (profile still shared): 0
hs0 group after nmcli device modify back to shared: 3
hs0 group after down: 0
```

</details>

Fixes QubesOS/qubes-issues#11320

Written with AI assistance: AI models found the bug in an automated audit, wrote the patch and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
