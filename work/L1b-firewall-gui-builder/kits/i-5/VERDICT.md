# i-5 qubes-core-agent-linux: stopping/restarting qubes-firewall deletes the enforcement tables (QubesOS/qubes-issues#11352)

Recommendation: **SUBMIT a PR with `Fixes QubesOS/qubes-issues#11352`; no new comment on the issue** (our
2026-12-10 diagnosis comment is already there, no maintainer reply since; the PR appears in the issue timeline).
Suggested title suffix `[bug:mid]` (fail-open that contradicts the documentation; not a security issue under
the threat model because stopping the service needs root in the net qube).

## Facts (checked 2026-12-12)
- Issue #11352 (emanruse, `needs diagnosis`): no maintainer reply. The reporter thinks stop = open may be fine.
  Design intent: the firewall docs say a stopped service fails closed, and unman (doc maintainer) wrote on
  QubesOS/qubes-doc#1657 (2026-04-14): "the firewall fails closed if the service is not running ... That would be a
  major bug that I cant reproduce." So the fix matches the documented intent; a maintainer still decides.
- Upstream `main` 573c5c0 / `release4.3`: `cleanup()` still runs `delete table ip/ip6 qubes-firewall`.
- Fix (4 changed lines + 2 test expectations): `cleanup()` flushes `qubes-forward`; `init()` replaces the tables in
  one transaction. Branch `i5-stop-keep-drop` (commit 7a66877, unsigned) in `src/qubes-core-agent-linux`; patch in
  `patch/`. Dropped from the tracker's version: the extra `test_firewall_leaks.py` file and spec change.
- Cherry-picks cleanly to `release4.3`; merge-tree clean against #703 #704 #705 #710 #711 #712 and with i-2.
- Related, not fixed: QubesOS/qubes-issues#10859 (error on stop on Fedora 43).

## Evidence
- Live, bare metal (perf3bm): stock leaks 1 packet after `systemctl stop` and 6 during 5 restarts; the fix leaks
  0 and 0; accept rules work before/after restarts with both; no warnings in the service journal. Proof:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1bca1699f44e89f52caecb24a08283c9d90481fc/proofs/QubesOS__qubes-issues__11352/README.md
- Harness: real init/apply_rules/cleanup in netns (nft 1.0.9), same result; also shows a crash-restart
  duplicating the forward rules on `main` but not with the fix.
- Unit: 22 pass; test_006/test_007 fail on `main`.
- Not covered: RPM build; Debian template live; behaviour change for unrestricted qubes during a stop is by design
  of the fix and stated in the PR.

## Planned text
`pr.md`, `commit-msg.txt`, `issue.md` (explains: no new issue or comment).
