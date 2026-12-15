# Context for the PR 22 plan (facts from the repository at master 919cbd69)

## ND accept rules already in the repository (git grep on master)
usr/bin/whonix-gateway-firewall:342:  ${nftables_cmd} add rule inet filter output icmpv6 type "{ nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect }" counter accept
usr/bin/whonix-host-firewall:141:  ${nftables_cmd} add rule inet filter output icmpv6 type "{ nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect }" counter accept
usr/bin/whonix-workstation-firewall:189:  ${nftables_cmd} add rule inet filter input icmpv6 type "{ nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect }" counter accept
usr/libexec/whonix-firewall/firewall-common:405:  ${nftables_cmd} add rule inet filter input icmpv6 type "{ nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect }" counter accept

Host firewall comment above its output ND rule (whonix-host-firewall:136-140):
  ## Accept ICMPv6 neighbor discovery.
  ## Required for IPv6 connectivity: without ND, the host cannot discover
  ## routers or resolve link-layer addresses of IPv6 neighbors.
  ## Matches the gateway and workstation firewall behavior.

## Golden rulesets
test-output/.gitignore: "Canonical artifacts are in old/ and new/ subdirectories."
test-output/new/workstation-default.nft:38 and workstation-ip-list.nft:38 and workstation-timesync.nft:76 hold
"add rule inet filter output ip protocol != tcp counter reject".
CI (.github/workflows/local-firewall-tests.yml) does not compare against them; it runs the suite and, on PRs, diffs
base vs PR generated scripts. Master's generated workstation-default.nft and workstation-ip-list.nft are byte-identical
to the golden files in a Debian 13 container; the others differ only in skuid numbers (environment).
Rule-changing commits that updated the golden files in the same commit: e991bd2 "Add IPv6 uRPF anti-spoofing at
internal ingress" (9 golden files, +2 lines each), 6224584 "Make uRPF anti-spoofing unconditional across modes".

## Test helper
assert_contains uses grep (regex). The existing gateway-default and host-default tests assert "nd-neighbor-solicit".

## Suite results today (Debian 13 container, nftables 1.1.3-1, CI=true as in CI)
master: 95 passed, 0 failed; old head ce33b36f: 95 passed, 0 failed.
