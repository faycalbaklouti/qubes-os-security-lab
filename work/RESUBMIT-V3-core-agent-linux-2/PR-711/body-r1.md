When a net qube switches to another DNS server, its client qubes keep sending DNS queries to the old server. This affects any UDP socket or TCP connection that already sent to a Qubes DNS address (10.139.1.1 or 10.139.1.2). It also happens when the net qube is left with no DNS server: old sockets still reach the old one. NAT rules apply only to new connections. Replacing the `dnat-dns` rules therefore leaves the existing conntrack entries on their old mapping.

After the new rules are loaded, this deletes the UDP and TCP port 53 conntrack entries for the Qubes DNS addresses. Deleting them before the load would let a new query recreate the old mapping. nft now runs as a child process instead of replacing the script, so the deletion can run after it. conntrack's output and exit status are ignored, as conntrack_drop() in qubesagent/firewall.py does. As a result, a failing conntrack is not reported, and the script still exits 0 with the new rules loaded.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with a client qube, a test net qube and an uplink qube serving two stand-in DNS servers, OLD and NEW. With the released 4.3.48 package and with a control build of v4.3.48, an open UDP socket to the primary Qubes DNS address kept reaching OLD after the switch to NEW. With this commit it moved to NEW, got nothing once the net qube had no DNS server, and an open TCP connection to port 53 was reset. New sockets, other traffic, the exit status and `./run-tests` were unchanged, and I got the same result with NetworkManager as the trigger and on a Debian 13 net qube. I didn't test a Whonix gateway or IPv6 DNS servers. Full logs: PROOF_URL

</details>

<details><summary>Released package: queries OLD / NEW per phase (DNS = OLD, OLD+NEW, NEW, none)</summary>

```
## dns-stock.log: package 4.3.48-1.fc44.noarch, script sha256 446823d3f5c3...
| UDP socket to the primary Qubes DNS address | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 replies=100 |
```

</details>

<details><summary>With this commit</summary>

```
## dns-patched.log: package 4.3.48-1.rccal.pr711b.fc44.noarch, script sha256 aa458b951467...
| UDP socket to the primary Qubes DNS address | 15 / 0 | 21 / 0 | 0 / 23 | 0 / 0 | sent=86 replies=67 |
| TCP connection to the primary address, port 53 | 15 / 0 | 21 / 0 | 0 / 0 | 0 / 0 | sent=42 echoed=0 error=[Errno 104] Connection reset by peer |
```

</details>

<details><summary>Control build of v4.3.48</summary>

```
## dns-control.log: package 4.3.48-1.rccal.base.fc44.noarch, script sha256 446823d3f5c3...
| UDP socket to the primary Qubes DNS address | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
```

</details>

Fixes QubesOS/qubes-issues#11376

Written with AI assistance: AI models found the bug in an automated audit, wrote the patch and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
