A compromised qube can keep using a connection to a blocked port range, or a connection without a port such as ICMP, GRE or ESP, after the user tightens its firewall rules, although its net qube should stop it. I showed this on Qubes OS 4.3.2. With qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an old connection to port 18080 after `drop proto=tcp dstports=2000-20000`, and a running ping kept its replies after `drop proto=icmp`. With this change both stopped, on Fedora 44 and Debian 13 firewall qubes.

The forward chain accepts established traffic before any per-qube rule, so qubes-firewall deletes the conntrack entries of connections that the new rules block. It compares the bounds of a port range as strings, so a connection to port 18080 does not match 2000-20000. And it skips entries without a destination port, so ICMP, GRE and ESP flows keep going.

Compare the bounds as numbers. Keep entries without a port and handle them the way the nft rules do: port and DNS rules never match them, and an "icmp" rule also covers ICMPv6. A rule's ICMP type must also match the entry's, so that `drop proto=icmp icmptype=13` does not cut a running ping and `icmptype=8` does. Take the destination from the original direction. Delete ICMP entries by type, and entries that conntrack lists as "unknown" by protocol number.

The first commit only carries the ICMP type next to the port and doesn't change behaviour. The second is the fix, and the third adds the tests. Each one passes the repository's tests on its own.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with firewall qubes running stock 4.3.48 code, this series or the series without the fix commit, as RPMs on Fedora 44 and a copied file on Debian 13. With the stock and the reverted code, a client's old connection to port 18080 and its ping survived every rule change. With this series, the 18080 connection stopped under `drop proto=tcp dstports=2000-20000`, and the ping stopped under `drop proto=icmp icmptype=8` and `drop proto=icmp` but kept going under `icmptype=13`. The client's allowed connection to port 30000 kept going in every arm, and after `qvm-firewall reset` new connections worked and qubes-firewall logged no error. DNS rules, GRE, ESP, "unknown" protocols and IPv6 are covered only by the three new unit tests, which fail on main and with the fix reverted (full logs: PROOF_URL).

</details>

<details><summary>Stock 4.3.48 (Fedora 44 firewall qube)</summary>

Each count covers 4 to 14 seconds after the change. The client sends 100 bytes every 0.2 s on each connection and pings every 0.2 s.

```
### step 1: drop tcp 2000-20000 and drop icmp type 13 (ping uses type 8)
server bytes on the old connection to port 18080: 5000
server bytes on the old connection to port 30000: 5000
ping replies (ping1): 48
### step 2: drop icmp type 8 instead of type 13
ping replies (ping1): 48
### step 3: reset, a new ping, then drop all icmp
ping replies (ping2): 48
```

</details>

<details><summary>With this series (Fedora 44 firewall qube)</summary>

```
### step 1: drop tcp 2000-20000 and drop icmp type 13 (ping uses type 8)
server bytes on the old connection to port 18080: 0
server bytes on the old connection to port 30000: 5000
ping replies (ping1): 48
### step 2: drop icmp type 8 instead of type 13
ping replies (ping1): 0
### step 3: reset, a new ping, then drop all icmp
ping replies (ping2): 0
```

</details>

Fixes QubesOS/qubes-issues#11321

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
