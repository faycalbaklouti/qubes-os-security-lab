Shape round 4 for Whonix/whonix-firewall#22 on the exact tree that ships:
tree 935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f, head dbf0f906707fe71ace07a7fa6a7cec5f49a81bc7 (branch rework-3type, base master 919cbd69).
`git diff --shortstat master`: 5 files changed, 20 insertions(+), 6 deletions(-) (same as the round-3 tree; the script hunk is +3/-1).

What changed since round 3: the round-3 blocking point was applied as a pure removal. The new output accept, the order
check and the three generated rulesets list only nd-router-solicit, nd-neighbor-solicit and nd-neighbor-advert
(nd-router-advert and nd-redirect removed). The orchestrator picked this tree and granted round 4 (GRANT-ROUND-4).
The fix commit message was rewrapped so the mode name "timesync-fail-closed" is no longer split across lines; the tree
is unchanged by that.

Evidence on this tree (suite-results-r4.txt, produced by ci/r4-verify.sh in the repository's Debian 13 CI container):
- dry-run suite as CI runs it: 95 passed, 0 failed on master and on each of the three commits; reloadfirewall_errexit rc=0.
- the order check fails (94 passed, 1 failed, only that check) on six arms: fix reverted with tests kept, ND accept and
  reject swapped, both moved below the full-mode accept, ND verdict drop, nd-neighbor-advert removed, and the
  five-type list.
- rulesets per mode, master vs this tree, all `nft --check` ok: full, timesync-fail-closed and outgoing_allow_ip_list
  change by exactly the two lines; allow-udp and tunnel are byte-identical. The tracked test-output/new files equal the
  generated ones (container user IDs aside).
- dpkg-buildpackage -b: 3:19.6-1 for stock and fix; the packages differ only in /usr/bin/whonix-workstation-firewall.
- style-check: 0 FAIL on the three commit messages; shape 0 FAIL, 4 WARN (same-stmt x3 are the generated rulesets;
  old-tests is the IPv4-only assertion replaced by the order check).
A live run of the built packages on a Qubes-Whonix gateway and workstation follows this round and goes in the PR's
testing fold.
