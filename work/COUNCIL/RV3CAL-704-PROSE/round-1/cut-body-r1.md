When a user tightens firewall rules, a compromised qube can keep using connections its net qube should block: those to a newly blocked port range or without a port (ICMP, GRE or ESP). On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, the server still received 5000 bytes in 10 seconds on an existing connection to port 18080 after `drop proto=tcp dstports=2000-20000`. Ping still got replies after `drop proto=icmp`. Both stopped with the fix.

The forward chain accepts established traffic before per-qube rules, so qubes-firewall must delete newly blocked connections from conntrack. It compares port ranges as strings, so 18080 falls outside 2000-20000. It also skips entries without a destination port.

Compare the bounds as numbers. Check portless entries as nft does: port and DNS rules never match them, and `icmp` also covers ICMPv6. Match the rule's ICMP type against the entry's so dropping type 13 leaves ping running and dropping type 8 stops it. Use the original destination. Delete ICMP entries by type, and entries that conntrack lists as "unknown" by protocol number.

The first commit records the ICMP type alongside the port without changing behaviour. The next two fix the bug and add tests, respectively.

<details><summary><strong>Testing and verification</strong></summary>

Each commit passes the repository's tests. On bare-metal Qubes OS 4.3.2, I tested stock 4.3.48, this series and the series with the fix reverted (Fedora 44 RPMs, Debian 13 file copies). With stock and reverted code, the existing connection to port 18080 and the ping survived every rule change. With this series, the 18080 connection stopped under `drop proto=tcp dstports=2000-20000`, and the ping stopped under `drop proto=icmp icmptype=8` and `drop proto=icmp` but kept going under `icmptype=13`. The allowed connection to port 30000 survived every run. After `qvm-firewall reset`, new connections worked and qubes-firewall logged no error. DNS rules, GRE, ESP, "unknown" protocols and IPv6 are covered only by the three new unit tests, which fail on main and with the fix reverted (full logs: PROOF_URL).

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
