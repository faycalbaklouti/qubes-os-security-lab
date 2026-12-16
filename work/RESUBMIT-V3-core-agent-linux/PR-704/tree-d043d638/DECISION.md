# QubesOS/qubes-core-agent-linux#704: decision (RESUBMIT-V3, 16 Dec 2026)

**Rewrite.** The posted head `4278ce10` (2 files, +309 -62, written by Gemini 4 Carbon) is replaced by three commits on main
`573c5c05`, final tree `d043d638f57ea4a906011df39d0ece921630d469`:

1. `6c057e91` "firewall: track the ICMP type of conntrack entries" (tree `a888ebb2`): the tuple becomes
   `(proto, dst, dport, icmptype)`; no behaviour change, because entries without a destination port are still skipped. The
   two existing tests that spell out tuples get their fourth `None` here, so that the fix commit touches no test.
2. `c4df40b5` "firewall: fix port-range check and portless conntrack drop" (tree `510e326d`): `qubesagent/firewall.py` only.
3. `107e4926` "firewall: add tests for dropping blocked conntrack entries" (tree `d043d638`): `test_011` to `test_013`.

Item kind `pr-revision`. Code by Claude Opus 5.5: the candidate of lane RESUBMIT-CODE-core-agent-linux (15 Dec) and this
lane's test rework and commit layout.

## The problem (QubesOS/qubes-issues#11321)

A qube keeps using connections it opened before its rules were tightened. The forward chain accepts established traffic
before the per-qube rules, so qubes-firewall deletes the conntrack entries of connections that the new rules block. It
compares port-range bounds as strings (18080 doesn't match 2000-20000) and skips every entry without a destination port
(ICMP, GRE, ESP), so those connections keep working.

## Owner and the change

- `FirewallWorker.is_blocked()` decides whether the new rules still allow a tracked flow, mirroring the nft rules of
  `NftablesWorker.prepare_rules()`; `conntrack_get_connections()` parses `conntrack -L`; `conntrack_drop()` deletes one entry;
  `apply_rules_family()` is their only caller. All changes stay in these three functions.
- Bounds compared as numbers. Entries without a port are kept; port and DNS rules never match them (nft builds only
  `tcp dport`/`udp dport` matches for those); conntrack's `icmpv6` is compared as the rules' `icmp` (as `prepare_rules()`
  maps `icmp` to `icmpv6` for IPv6); a rule's `icmptype` must equal the entry's original `type=`; the first `dst=` is the
  destination; `unknown` protocols are deleted by number (`conntrack -D --proto unknown` fails, `--proto 50` works).
- Why the ICMP type: once ICMP entries reach `is_blocked()`, a type-specific rule would otherwise delete allowed ICMP flows
  (`drop proto=icmp icmptype=13` would match an echo flow) or keep blocked ones. The live run below shows both directions.
- Dropped from the posted head: the DNS-server matching changes (link-local zones, virtual DNS addresses), the validation
  helpers and `prepare_rules()` edits, `--family`, the caught `OSError`, the refusal of port rules for other protocols.
  Two unrelated mismatches stay in the tracker (TRACKER-NOTES.md of lane RESUBMIT-CODE-core-agent-linux).
- One place per idea: the `icmp`/`icmpv6` naming is mapped in `prepare_rules()` (rule to nft) and now in `is_blocked()`
  (conntrack to rule); they map different data in opposite directions, so there is no shared helper to call.

## Tests (three arms) and each commit on its own

Fedora 44 CI image, `./run-tests` then CI's shellcheck line (`ci/logs/`): main 35 OK; commit 1 35 OK; commit 2 35 OK;
commit 3 38 OK; main plus only the new tests: `test_011`, `test_012`, `test_013` FAIL by AssertionError; the final branch with
commit 2 reverted: the same three FAIL by AssertionError. Shellcheck clean (113 files) everywhere.

## Live proof

Bare-metal Qubes OS 4.3.2 (KSM off), a client behind a throwaway firewall qube, on stock 4.3.48, our build of v4.3.48 plus the
three commits, and the same build with the fix commit reverted, for Fedora 44 (RPMs) and Debian 13 (file copy). See FACTS.md
and the proof folder `proof-for-publish/QubesOS__qubes-core-agent-linux__704-conntrack/`. A first run had a harness bug
(every arm reused the first firewall qube) and is kept out of the proof; the second run checks the firewall.py hash of each
arm before it starts.

## Size

`git diff --shortstat` against main: posted head 2 files changed, 309 insertions(+), 62 deletions(-); revision 2 files
changed, 120 insertions(+), 26 deletions(-) (non-test: +28 -10).

## Council

RV3CAL-704 round 1 (plan): blocking, 2 points (fixtures in the fix commit, the matching ICMP type step), both fixed. Round 2
(patch): blocking, 2 points (the live proof, the IPv6 case hidden behind the IPv4 assertion), both fixed. Round 3 (shape, tree
`d043d638`): clean, ship. Critic in every round: GPT 6.3 Astra. Earlier plan rounds of lane RESUBMIT-CODE-core-agent-linux:
council RCAL-704 rounds 1 and 2.
