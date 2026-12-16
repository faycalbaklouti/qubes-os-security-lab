A net qube forwards new connections from its uplink to any interface that isn't a vif. In sys-net, for example, this allows forwarding between wired Ethernet and Wi-Fi. The qubes forward chain accepts by default and drops only traffic towards vifs. qubes-firewall accepts everything that doesn't come from a vif.

The chain now drops by default for IPv4 and IPv6. After the existing rules, it accepts new connections only from downstream qubes (group 2), interfaces shared by NetworkManager (group 3) and bridges in group 0. qubes-nmhook puts an interface in group 3 while its applied connection shares IPv4 or IPv6. It restores group 0 when sharing stops or the device goes down. The hook reads the applied connection over D-Bus, because `nmcli device modify` changes it without changing the profile. It never touches the uplink or vifs.

Forwarding from the uplink to another interface, including a published container port, now requires a custom-forward rule for new connections. All group 0 bridges qualify because nftables can't distinguish a container bridge from a bridge over a NIC.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2, with v4.3.48 plus this commit installed in a throwaway clone of fedora-44-xfce. I compared it with the official 4.3.48-1.fc44 package and a control build of v4.3.48. A throwaway net qube got emulated interfaces: an uplink, a tunnel-like interface, a second NIC and a bridge with a container. Pings from the uplink to each destination got 4/4 replies before the change and 0/4 after. Forwarding from the bridge and from a downstream qube to the uplink still worked, and so did an explicit custom-forward rule and a client of a NetworkManager shared connection. The interface switched between groups 3 and 0 as I toggled sharing with nmcli. `./run-tests` and CI's shellcheck pass. I didn't test Debian templates, a real Docker daemon, a real Wi-Fi hotspot or IPv6 traffic. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__705-v3/README.md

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
