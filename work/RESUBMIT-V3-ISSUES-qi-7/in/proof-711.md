# QubesOS/qubes-core-agent-linux#711: DNS DNAT changes flush port-53 conntrack flows (live test)

**Result: the PR fixes the bug for UDP and TCP on a live Qubes OS 4.3.2 system (bare metal), installed from the
built RPMs.** A client qube kept one UDP socket querying `10.139.1.1` every 0.5 s and one open TCP connection to
`10.139.1.1:53`. When the NetVM's DNS server changed, and then when DNS went away (`dnat-dns` in drop mode), the
stock agent left the old conntrack mapping in place: the client kept reaching the old server. With the PR the
flows were flushed: UDP moved to the new server and stopped in drop mode, and the TCP stream was reset.

| Phase (queries from the client's UDP socket, as logged by each upstream server) | Stock 4.3.48 | With #711 |
|---|---|---|
| A: DNS = OLD 192.0.2.53 | OLD 19 | OLD 19 |
| B: DNS switched to NEW 198.51.100.53 | OLD 21, NEW 0 | OLD 0, NEW 21 |
| C: no IPv4 DNS (`dnat-dns` = drop) | OLD 20 | 0 |
| conntrack in phase C | `... src=192.0.2.53 ... [OFFLOAD]` still present | none |
| TCP/53 stream across both changes (24 messages sent) | all 24 delivered to OLD | 11 to OLD, then `Connection reset by peer` |
| Regression: DNS restored, fresh queries | 6/6 answered | 6/6 answered |

## What was tested
- PR head tested: `672cdac443d76a347c41843c3ffa6008fd7ebdba`. `network/qubes-setup-dnat-to-ns` is identical in
  `main` and `release4.3`; the commit was cherry-picked onto `v4.3.48` and built as
  `qubes-core-agent*-4.3.48-1.l4pr711.fc44` RPMs (installed file has the PR head blob,
  `backport-equivalence.txt`), installed with `dnf upgrade` into a template clone (`logs/template-install.txt`).
- Chain: client `e2e-l4-cl` -> NetVM under test (`e2e-l4-n711s` stock / `e2e-l4-f711` patched) ->
  `e2e-l4-up`, which holds both "upstream DNS servers" (UDP responder `logs/wan_dns.py` logging each query, and a
  TCP/53 listener). The DNS change is made the way NetworkManager does it: `resolvectl dns eth0 <ip>` followed by
  `/usr/lib/qubes/qubes-setup-dnat-to-ns`. Script: `logs/s71x.sh` case `711`.
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, VM kernel 6.18.66-2, KSM off, dom0 boot_id `ef0697c8`.

## Not covered
- IPv6 DNS servers (the PR flushes IPv4 port-53 flows only, as stated).
