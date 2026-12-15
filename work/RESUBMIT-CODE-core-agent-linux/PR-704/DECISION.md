# PR-704 decision: rewrite

PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/704 `firewall: fix port-range check and portless conntrack drop [sec:mid]`
Head `4278ce10f8385b15ed429fef86cfb6e65000a47e` (tree `f9303bd0`), one commit on `main` `573c5c05` (still upstream's head, `git ls-remote` 2026-12-15 13:50 UTC).
Closes QubesOS/qubes-issues#11321 (ours, labels `P: default`, `C: networking`, `affects-4.3`, `needs diagnosis`).
Reviews and comments: none by a person; only the Codecov bot (snapshot of 2026-12-15 13:08 UTC). So nothing was asked, no reply is owed, and `reply_file` stays out of the queue item.
Decided by: Claude Opus 5.5 (this lane; the writer gate chose Opus 5.5 because Fable 5.2 and 5.1 were unavailable, family.note).

## What the issue asks for

Issue 11321 names two bugs and their expected behaviour:
1. `is_blocked()` compares port-range bounds as strings, so a flow to port 18080 does not match `2000-20000` and stays after `drop proto=tcp dstports=2000-20000`. Expected: bounds compared as integers.
2. `conntrack_get_connections()` skips every entry without `dport=`, so ICMP and other portless flows stay after `0 drop`. Expected: they are evicted.

## Why the current head does not meet the 14 Dec rules

| Rule | What the head does |
|---|---|
| C1.6 one problem, C3.3 nothing beyond the bug | A third change the issue never asked for: DNS-server matching in `is_blocked()` rewritten (link-local `%zone` addresses, the QubesDB virtual DNS addresses `/qubes-netvm-primary-dns`, a new rule for when they count). The proof README says it was never exercised live. |
| C3.1 smallest diff | 244 changed non-test lines (`firewall.py` +182 -62) where the two bugs need about 20. |
| C3.2 no new machinery, "no defensive checks inside trusted code" | Three new helpers (`_parse_port_range`, `_parse_icmptype`, `_dns_ips_for_family`) that validate values dom0 writes to QubesDB. `apply_rules_family()` runs `nft` before the conntrack pass, so a malformed port or ICMP type already fails there with `RuleApplyError`. |
| C3.3 | `prepare_rules()` changed (now raises `RuleParseError` on values nft would reject anyway), `--family` added to `conntrack -D`, `OSError` from `conntrack` caught and logged (the guide: "Errors visible, not hidden"), port rules newly refuse non-TCP/UDP protocols, DNS rules get a new precondition. |
| C3.7 one place per idea | `_parse_port_range()` is a second parser for `dstports` next to the one in `prepare_rules()`, which the head then rewires; connection tuples become 3 or 4 elements, unpacked with `*extra` in two functions. |
| C4.3 tests sized to the fix | 127 test lines, a third of them for the DNS behaviour above. |
| C5.1 | The message is a numbered change list; `Fixes:` with a colon is not counted by the builder's notifier. |
| C5.3 | `Co-authored-by: sisyphus-dev-ai` trailer (dropped by the user's rule of 14 Dec). |

## Owner note (C1.2)

1. Owner: `FirewallWorker.is_blocked()` decides whether the new rules still allow a tracked flow (it mirrors the nft rules that `NftablesWorker.prepare_rules()` builds); `conntrack_get_connections()` turns `conntrack -L` lines into flows; `conntrack_drop()` deletes one. All three run in the firewall qube on rules dom0 wrote to QubesDB, and `apply_rules_family()` is their only caller.
2. Existing parts to reuse: the `dstports.split('-')` idiom and the `icmp` to `icmpv6` naming of `prepare_rules()`; fixtures `TestFirewallWorker` (dummy worker with fixed `dns_addresses()`, `DummyQubesDB`), `@patch('subprocess.Popen')` with a `BytesIO` stdout as in `test_conntrack_get_connections`, and `TestNftablesWorker` with `run_nft` stubbed.
3. Sibling entry points: none; nothing else parses conntrack output or deletes entries.
4. Places this patch will change: `conntrack_drop()` (no `--dport` for a flow without a port), `conntrack_get_connections()` (keep portless entries, use the first `dst=`, delete `unknown` protocols by number), `is_blocked()` (bounds as integers, port and DNS rules never match a portless flow, conntrack's `icmpv6` compared as the rules' `icmp`).

## Decision after plan review

The initial choice to omit ICMP type matching is superseded. Option B in
PLAN.md is the current decision. The candidate keeps one four-field tuple
and uses the original ICMP type for matching and deletion. Otherwise a
type-specific rule can remove an allowed connection to the same destination.
The candidate is not cleared for submission. See round 2 and SUMMARY.md.

## Original scope before round 1

Keeps the two fixes the issue asks for, written into the three functions above. Measured on kernel 7.0 with conntrack 1.4.8 in throwaway network namespaces (`scratch/ct-probe.sh`): an ESP flow prints as `unknown  50 ...` and `conntrack -D --proto unknown` fails (`'unknown' unsupported protocol`, exit 2) while `--proto 50` deletes it; ICMP and GRE entries delete without `--dport`; an ICMP line carries the reply tuple's `dst=` after the original one, so only the first `dst=` is the destination.

Drops: the DNS-server changes, the validation helpers and the `prepare_rules()` edits, `--family`, the `OSError` handling, the non-TCP/UDP port refusal, ICMP-type matching (the rules' `icmptype` stays unmirrored in `is_blocked()`, as on `main`), and the tool trailer. The DNS and non-TCP/UDP points are recorded as tracker notes (TRACKER-NOTES.md), not folded in.

Size before: 2 files, 309 insertions, 62 deletions. Candidate c3d9c2da:
2 files, 97 insertions, 26 deletions. Final shape review pending.
