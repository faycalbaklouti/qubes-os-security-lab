Shape round on the exact tree that will ship for QubesOS/qubes-core-agent-linux#714.
Base: main 573c5c057134b6966c2d507e671d7f55dfbd5e1b. Head e63e968e, tree ed6659f645466c148016687492c0c0deb03722a6 (same tree as the posted head 0392af3d).
Owner: NftablesWorker.prepare_rules() in qubesagent/firewall.py builds the per-rule protocol match in one place; IPv6 branch "ip6 nexthdr {}" -> "meta l4proto {}". IPv4 branch ("ip protocol") unchanged: IPv4 has no extension headers. The static rule files already use meta l4proto (network/qubes-ipv6.nft lines 11, 23, 24; qubes-ipv4.nft 14, 16; vif-route-qubes 140); no Python helper builds this match.
Test: the four changed lines are the expected output of the existing test_003_prepare_rules6, which asserts the generated IPv6 rules; one commit because the fix alone fails the old expectations and the new expectations alone fail on main (arms in the lane's ci-logs/arms-714.txt).
Duplication count: "ip6 nexthdr" in qubesagent/: 2 on base (code + test), 0 on head.
Checks: ./run-tests and CI shellcheck pass on main and on the commit; test_firewall 22/22 with the commit.
