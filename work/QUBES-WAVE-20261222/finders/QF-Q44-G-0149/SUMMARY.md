# Audit Summary: Q44-G-0149

- **Chunk:** `Q44-G-0149` (`trees/r44`, class `G`, 152 lines across 3 files in `qubes-core-agent-linux/package-managers/`)
- **r43 parity:** All 3 files are byte-for-byte identical between `trees/r43` and `trees/r44`.
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0149 LEDGER.tsv` -> `OK Q44-G-0149 rows=3` (exit 0)

## Function Counts

| Category | Count |
| --- | ---: |
| Total functions | 3 |
| clean | 2 |
| lead | 0 |
| unreachable | 0 |
| not-built | 1 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found.

## Per-Function Verdict Summary

1. `qubes-core-agent-linux/package-managers/upgrades-installed-check:<script-main>` (`13-77`): `clean` — local guest script invoked only by `upgrades-status-notify:22` with 0 or 1 hardcoded argument; relies on signed package-manager checks and fail-safe exits; latent double-quoted `awk "/^Inst/{ print $2 }"` bug at line 47 has no untrusted cross-boundary caller.
2. `qubes-core-agent-linux/package-managers/upgrades-status-notify:<script-main>` (`3-28`): `clean` — local root hook/timer wrapper with `set -e`, allow-listed `skip-refresh` argument, and constant `'0'`/`'1'` payload to `dom0` `qubes.NotifyUpdates`.
3. `qubes-core-agent-linux/package-managers/yum-qubes-hooks.py:posttrans_hook` (`31-47`): `not-built` — legacy Python 2 `yum` plugin whose `install-yum` Makefile target is unused by all RPM, Debian, and Arch packaging specs in `r44` and `r43`.
