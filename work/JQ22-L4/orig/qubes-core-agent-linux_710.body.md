`network/qubes-iptables` checks `[ "$ipt" = "ip6tables" ]` inside a loop over `ipv4 ipv6`, so `qubes-ipv6-disabled.nft` never loads when IPv6 is disabled and `qubes-ipv6.nft` (`forward policy accept`) is loaded instead.

Compare against `ipv6`, preserve `established,related` and empty `custom-*` chains in `qubes-ipv6-disabled.nft`, and delete `table ip6 qbs-filter` when `qubes-ipv6.nft` loads.

Tested with `./run-tests` (`38/38`), `pytest qubesagent/test_qubes_iptables.py` (`3/3`), `shellcheck`, `nft -c`, and Linux network namespaces. Clean cherry-pick to `release4.3` and `0` merge conflicts across all 22 active PRs.

Fixes QubesOS/qubes-issues#11375

Written with AI assistance.
