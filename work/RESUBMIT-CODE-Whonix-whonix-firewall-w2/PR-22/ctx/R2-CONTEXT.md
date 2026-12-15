# Context for round 2 (patch) of the Whonix/whonix-firewall#22 revision

The patch replaces the PR's current head ce33b36f (one commit, force-pushed by the judge, signed then).
Round-1 answers: round-1-RESPONSES.md (attached). Base master 919cbd69 (tag 19.6-1).

## Evidence so far (Debian 13 container, nftables 1.1.3-1, as CI runs the suite: CI=true ./tests/test_firewall_dry_run.sh)
== pr22-base-with-test
dry-run suite rc=1: ./tests/test_firewall_dry_run.sh: Results: 94 passed, 1 failed (14 tests)
./tests/test_firewall_dry_run.sh: FAIL: workstation-default: missing ICMPv6 ND accept followed by non-TCP reject
reloadfirewall errexit rc=0: ./tests/test_reloadfirewall_errexit.sh: all reloadfirewall regression tests passed
== pr22-rev
dry-run suite rc=0: ./tests/test_firewall_dry_run.sh: Results: 95 passed, 0 failed (14 tests)
reloadfirewall errexit rc=0: ./tests/test_reloadfirewall_errexit.sh: all reloadfirewall regression tests passed
== pr22-rev-reverted
dry-run suite rc=1: ./tests/test_firewall_dry_run.sh: Results: 94 passed, 1 failed (14 tests)
./tests/test_firewall_dry_run.sh: FAIL: workstation-default: missing ICMPv6 ND accept followed by non-TCP reject
reloadfirewall errexit rc=0: ./tests/test_reloadfirewall_errexit.sh: all reloadfirewall regression tests passed
== pr22-rev-misordered
dry-run suite rc=1: ./tests/test_firewall_dry_run.sh: Results: 94 passed, 1 failed (14 tests)
./tests/test_firewall_dry_run.sh: FAIL: workstation-default: missing ICMPv6 ND accept followed by non-TCP reject
reloadfirewall errexit rc=0: ./tests/test_reloadfirewall_errexit.sh: all reloadfirewall regression tests passed

== workstation modes (base vs head)
master: allow-udp: nft --check ok
master: full: nft --check ok
master: timesync: nft --check ok
master: ip-list: nft --check ok
master: tunnel: nft --check ok
pr22-rev: allow-udp: nft --check ok
pr22-rev: full: nft --check ok
pr22-rev: timesync: nft --check ok
pr22-rev: ip-list: nft --check ok
pr22-rev: tunnel: nft --check ok
allow-udp: identical to base
full: differs from base:
38c38,39
< add rule inet filter output ip protocol != tcp counter reject
---
> add rule inet filter output icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect } counter accept
> add rule inet filter output meta l4proto != tcp counter reject
timesync: differs from base:
76c76,77
< add rule inet filter output ip protocol != tcp counter reject
---
> add rule inet filter output icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect } counter accept
> add rule inet filter output meta l4proto != tcp counter reject
ip-list: differs from base:
38c38,39
< add rule inet filter output ip protocol != tcp counter reject
---
> add rule inet filter output icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect } counter accept
> add rule inet filter output meta l4proto != tcp counter reject
tunnel: identical to base

== lint
master: 7 shellcheck findings in whonix-workstation-firewall, 0 in the test
pr22-rev: 7 shellcheck findings in whonix-workstation-firewall, 0 in the test
same shellcheck findings (by message) on base and head
bash -n ok: usr/bin/whonix-workstation-firewall
bash -n ok: tests/test_firewall_dry_run.sh


## Package build (Debian 13, debhelper 13.24.2, dpkg-buildpackage -b -us -uc)
- master 919cbd69 -> whonix-firewall_19.6-1_all.deb, files identical to the official package from deb.whonix.org trixie-developers
  (sha256 d6ecafca...); this revision's build differs from it only in /usr/bin/whonix-workstation-firewall.

## Live run
In progress on a Qubes OS 4.3.2 lab (throwaway Whonix-Gateway 18 and Whonix-Workstation 18 clones, stock 3:19.6-1 vs this
build, the arms and checks listed in round-1-RESPONSES.md). Its logs go into the shape round.
