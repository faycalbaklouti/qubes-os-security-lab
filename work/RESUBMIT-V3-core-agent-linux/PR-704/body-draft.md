A compromised qube can keep using a connection to a blocked port range, or a connection without a port such as ICMP, GRE or ESP, after the user tightens its firewall rules, although its net qube should stop it. On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an old connection to port 18080 after `drop proto=tcp dstports=2000-20000`, and a running ping kept its replies after `drop proto=icmp`. With this change both stopped, on Fedora 44 and Debian 13 firewall qubes.

The forward chain accepts established traffic before any per-qube rule, so qubes-firewall deletes the conntrack entries of connections that the new rules block. It compares the bounds of a port range as strings, so a connection to port 18080 does not match 2000-20000. And it skips entries without a destination port, so ICMP, GRE and ESP flows keep going.

Compare the bounds as numbers. Keep entries without a port and handle them the way the nft rules do: port and DNS rules never match them, and an "icmp" rule also covers ICMPv6. A rule's ICMP type must also match the entry's, so that `drop proto=icmp icmptype=13` does not cut a running ping and `icmptype=8` does. Take the destination from the original direction. Delete ICMP entries by type, and delete protocols that conntrack lists as "unknown" by number.

The first commit only carries the ICMP type next to the port and doesn't change behaviour. The second is the fix, and the third adds the tests. Each one passes the repository's tests on its own.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2. Each arm had a client behind a new firewall qube, with TCP connections to ports 18080 and 30000 and a ping running while dom0 changed the client's rules. On Fedora 44 I compared the stock 4.3.48 package, an RPM of v4.3.48 plus this series, and that build with the fix commit reverted. On Debian 13 I copied the same three versions of `firewall.py` over the packaged file and built no .deb. With the stock and the reverted code, the old 18080 connection and the ping kept going after every change. With this series, the 18080 connection stopped under the range rule. The ping kept going under `drop proto=icmp icmptype=13` and stopped under `icmptype=8` and under `drop proto=icmp`. The allowed connection to port 30000 kept going in every arm. After `qvm-firewall reset`, a new connection and a new ping worked, and qubes-firewall logged no error. Three new tests in `TestNftablesWorker` fail on main and with the fix reverted, and they pass with it. DNS rules, GRE, ESP, "unknown" protocols and IPv6 are covered by these unit tests only. Full logs: PROOF_URL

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
