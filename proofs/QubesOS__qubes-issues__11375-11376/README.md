# qubes-core-agent-linux network-namespace and CI runs behind qubes-issues#11375 and #11376

The real qubes-iptables / qubes-setup-dnat-to-ns scripts and nft rulesets from main 573c5c05 and from each fix, loaded with real nft and conntrack in Linux network namespaces (not a Qubes qube), plus the project's CI pytest run. The bare-metal Qubes run of both PRs is in trace 66, parts 2 and 3.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`netns-packet-test.log`](netns-packet-test.log) | 2829 |
| [`ci-pr-01-ipv6-disabled.log`](ci-pr-01-ipv6-disabled.log) | 5754 |
| [`ci-pr-02-dnat-conntrack.log`](ci-pr-02-dnat-conntrack.log) | 6017 |
| [`verify_adv49_netns.py`](verify_adv49_netns.py) | 19648 |
