# RV3CAL-704 round 2 (patch): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Critic: GPT 6.3 Astra. Result: blocking, 2 points,
both fixed. `git diff --shortstat` against main: before the round 2 files changed, 113 insertions(+), 26 deletions(-); after
it 2 files changed, 120 insertions(+), 26 deletions(-). The growth is test lines only: the IPv6 case as its own test and the
port 3000 case the critic asked for (C3.8 b: the failures were reproduced on main and with the fix reverted).

## Blocking

1. The installed-package test was missing: done. Bare-metal Qubes OS 4.3.2 (KSM off), six arms: Fedora 44 firewall qubes
   with the stock 4.3.48 package, an RPM built from v4.3.48 plus the three commits, and the same build with the fix commit
   reverted; Debian 13 with the stock file, the PR's file and the reverted file copied over the packaged one. The blocked
   TCP connection (port 18080) stopped only with the PR (0 bytes in 10 s instead of 5000); the allowed one (30000) kept
   going in every arm; the ping survived the non-matching `drop proto=icmp icmptype=13` in every arm and stopped under
   `icmptype=8` and under `drop proto=icmp` only with the PR. Each arm checks the firewall.py hash first. A first run had a
   harness fault (every arm reused the stock firewall qube) and is kept out of the result. Logs:
   proof-for-publish/QubesOS__qubes-core-agent-linux__704-conntrack/logs/live/.
2. The IPv6 case sat after the IPv4 assertion: fixed. It is `test_013_apply_rules_drop_icmpv6` now, without `reset_mock()`.
   On main plus only the tests and on the final branch with the fix reverted, `test_011`, `test_012` and `test_013` each
   fail by assertion (ci/logs/pr704-arm-*.txt).

## Non-blocking

- Ownership and scope, parsing and deletion, rule matching, the fourth tuple field, commit structure: agreed, no change.
- Port 3000 in the range test: accepted, added (a deletion expected; lexically "3000" > "20000").
- Commit subjects and the `firewall:` prefix: kept; the repository's history uses it for this file (f2bd5c5e
  "firewall: remove debug print", 2c80b1c9 "firewall: avoid crash on qubesdb long path errors"). The fix commit's subject is
  the PR's title, which maintainers have seen since 4 Dec.
- Commit 1 wording ("A rule can block one ICMP type while allowing another. The parser still skips entries without a
  destination port."): accepted.
- Commit 2 wording (lead with the user-visible problem, present tense, "Use the original destination", entries rather than
  protocols): accepted.
- Commit 3 wording: accepted in substance ("Check which connections the firewall selects for deletion ...").
- Evidence placement: agreed; the commit messages carry no logs or disclosure.
