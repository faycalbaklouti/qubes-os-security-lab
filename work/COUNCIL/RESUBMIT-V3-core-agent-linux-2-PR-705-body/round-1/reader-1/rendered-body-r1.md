A net qube forwards new connections from its uplink to any interface that isn't a vif. In sys-net, for example, this allows forwarding between wired Ethernet and Wi-Fi. The qubes forward chain accepts by default and drops only traffic towards vifs. qubes-firewall accepts everything that doesn't come from a vif.

The chain now drops by default for IPv4 and IPv6. After the existing rules, it accepts new connections only from downstream qubes (group 2), interfaces shared by NetworkManager (group 3) and bridges in group 0. qubes-nmhook puts an interface in group 3 while its applied connection shares IPv4 or IPv6. It restores group 0 when sharing stops or the device goes down. The hook reads the applied connection over D-Bus, because `nmcli device modify` changes it without changing the profile. It never touches the uplink or vifs.

Forwarding from the uplink to another interface, including a published container port, now requires a custom-forward rule for new connections. All group 0 bridges qualify because nftables can't distinguish a container bridge from a bridge over a NIC.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11320

Written with AI assistance: AI models found the bug in an automated audit, wrote the patch and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
