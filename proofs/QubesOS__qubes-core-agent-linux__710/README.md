# qubes-core-agent-linux#710, earlier head `a70960a7`: IPv6 rules of a net qube with IPv6 off

A net qube with IPv6 off, which is the default, took a global IPv6 address and a default route from its upstream qube with the stock agent 4.3.48. The agent loads the IPv6-enabled firewall ruleset there (`ip6 qubes` with forward `policy accept`), so the net qube accepts Router Advertisements. With head `a70960a7` of the pull request, the net qube loads the IPv6-disabled ruleset instead, and the same Router Advertisements leave it with only its link-local address. The test ran on a live Qubes OS 4.3.2 system, with the agent installed from built RPMs.

[QubesOS/qubes-core-agent-linux#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) is open on 18 December 2026. It was revised on 16 December 2026 to head `b6348647`, which changes the rule files further and adds a unit test in its own commit. The [record of that revision](../QubesOS__qubes-core-agent-linux__710-v3/README.md) has its own live runs, and the PR description links it.

## Result

The upstream qube sent Router Advertisements for 2001:db8:f5::/64 to the net qube under test, which had IPv6 off.

| Check | Stock 4.3.48 | With #710 |
|---|---|---|
| IPv6 tables | `ip6 qubes` (input drop, forward **accept**), `ip6 qubes-firewall` | `ip6 qbs-filter` (input drop, forward drop), `ip6 qubes` (no base chains), `ip6 qubes-firewall` |
| IPv6 addresses of the net qube after the RA | **a global address** + link-local | link-local only |
| IPv6 default route of the net qube after the RA | **a default route** learned from the RA | none |
| Regression: client IPv4 through the net qube, and the services `qubes-iptables`, `qubes-firewall`, `qubes-network` | ok, active | ok, active |

On stock the global address was `2001:db8:f5:0:216:3eff:fe5e:6c00/64`, and the route was `default via fe80::fcff:ffff:feff:ffff dev eth0 proto ra`. With the PR, the `ip6 qubes` table has only the empty chains kept for user rules.

No downstream IPv6 leak was shown on stock either. Downstream forwarding stays blocked by `ip6 qubes-firewall`, whose forward chain has `policy drop`.

As a regression check, a net qube was booted with the `ipv6` feature on. It loads the same IPv6-enabled ruleset as stock and no `qbs-filter` table ([stock](logs/regression-ipv6-on-stock.txt), [with the PR](logs/regression-ipv6-on-pr710.txt)).

Raw logs: [`logs/before-stock.txt`](logs/before-stock.txt) for the stock agent and [`logs/after-pr710.txt`](logs/after-pr710.txt) for the PR. [`traces.md`](traces.md) groups the same traces by run in folded blocks.

## How it was tested

Tested PR head: `a70960a736e6075a7d68b403f7b5475069bf4708`. The changed runtime files are byte-identical in `main` and `release4.3`:

- `network/qubes-iptables`
- `network/qubes-ipv6.nft`
- `network/qubes-ipv6-disabled.nft`

So the commit was cherry-picked onto `v4.3.48`, which is what Qubes 4.3.2 templates run. It was built as `qubes-core-agent*-4.3.48-1.l4pr710.fc44` RPMs in a Fedora 44 container, with `rpmbuild -bb` from the spec file in the repository. The installed files have the blob hashes of the PR head ([`backport-equivalence.txt`](backport-equivalence.txt), sha256 in the logs).

The RPMs went into a throwaway clone of `fedora-44-xfce` with `dnf upgrade`. The install log is [`logs/template-install.txt`](logs/template-install.txt). The "before" net qube uses the stock signed 4.3.48 packages from `fedora-44-xfce`.

The chain is client -> net qube under test -> upstream qube. The upstream qube sends the RAs with [`logs/ra.py`](logs/ra.py). The test script is [`logs/s71x.sh`](logs/s71x.sh), case `710`.

In the logs, client names end in `-cl` and upstream qube names in `-up`. The net qube under test ends in `-fws` with the stock agent and in `-f710` with the PR.

## Environment

Qubes OS 4.3.2 nested under KVM on a cloud host, with Xen 4.19.6 and qube kernel 6.18.66-2 (dom0 boot_id `7f0f933a`). KSM was on at the outer host. The test measures pass or fail, not a timing or memory figure.

## Not covered

- Enabling IPv6 on a running qube.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
