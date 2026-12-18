# qubes-core-agent-linux#711, earlier head `672cdac4`: DNS flows after a net qube's DNS servers change

When the DNS servers of a net qube change, a client qube with an open DNS flow keeps reaching the old server. The stock agent 4.3.48 leaves the old port-53 conntrack mapping in place. In the test a client qube kept one UDP socket querying `10.139.1.1` every 0.5 s and one open TCP connection to `10.139.1.1:53`. Meanwhile the net qube switched DNS servers and then disabled DNS (`dnat-dns` in drop mode). With head `672cdac4` of the pull request, the flows were flushed: UDP moved to the new server and stopped in drop mode, and the TCP stream was reset. The test ran on bare-metal Qubes OS 4.3.2 with the agent installed from built RPMs.

[QubesOS/qubes-core-agent-linux#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) is open on 18 December 2026. It was revised on 16 December 2026 to head `2a8ef7c4`, with a reworked change. The [record of that revision](../QubesOS__qubes-core-agent-linux__711-dns-conntrack/README.md), which the PR description links, has its own live runs on bare-metal Qubes OS 4.3.2.

## Result

Each upstream server counted queries from the client's UDP socket. OLD is 192.0.2.53 and NEW is 198.51.100.53.

| Phase | Stock 4.3.48 | With #711 |
|---|---|---|
| A: DNS = OLD | OLD 19 | OLD 19 |
| B: DNS switched to NEW | **OLD 21, NEW 0** | OLD 0, NEW 21 |
| C: no IPv4 DNS (`dnat-dns` = drop) | **OLD 20** | 0 |
| conntrack in phase C | stale entry still present | none |
| TCP/53 stream across both changes (24 messages sent) | **all 24 delivered to OLD** | 11 to OLD, then reset |
| Regression: DNS restored, fresh queries | 6/6 answered | 6/6 answered |

The stale conntrack entry in phase C is `... src=192.0.2.53 ... [OFFLOAD]`. With the PR, 11 messages reached OLD, and then the TCP client got `Connection reset by peer`.

Raw logs: [`logs/before-stock.txt`](logs/before-stock.txt) for the stock agent and [`logs/after-pr711.txt`](logs/after-pr711.txt) for the PR. [`traces.md`](traces.md) groups the same traces by run in folded blocks.

## How it was tested

Tested PR head: `672cdac443d76a347c41843c3ffa6008fd7ebdba`. The changed script, `network/qubes-setup-dnat-to-ns`, is identical in `main` and `release4.3`. So the commit was cherry-picked onto `v4.3.48` and built as `qubes-core-agent*-4.3.48-1.l4pr711.fc44` RPMs. The installed file has the blob of the PR head ([`backport-equivalence.txt`](backport-equivalence.txt)). The RPMs were installed with `dnf upgrade` into a template clone ([`logs/template-install.txt`](logs/template-install.txt)).

The chain is client -> net qube under test -> upstream qube. The upstream qube hosts both DNS server addresses. It runs a UDP responder that logs each query ([`logs/wan_dns.py`](logs/wan_dns.py)) and a TCP/53 listener.

The DNS change is made the way NetworkManager does it: `resolvectl dns eth0 <IP_ADDRESS>` followed by `/usr/lib/qubes/qubes-setup-dnat-to-ns`. The test script is [`logs/s71x.sh`](logs/s71x.sh), case `711`.

In the logs, client names end in `-cl` and upstream qube names in `-up`. The net qube under test ends in `-n711s` with the stock agent and in `-f711` with the PR.

## Environment

The host is bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and qube kernel 6.18.66-2 (dom0 boot_id `ef0697c8`). KSM was off, and the test measures pass or fail, not a timing or memory figure.

## Not covered

- IPv6 DNS servers. The PR flushes IPv4 port-53 flows only, as it states.
- A VPN qube. The test used a plain net qube, so it doesn't show whether a stale flow can send DNS outside a tunnel.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
