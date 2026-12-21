# Summary - XF44-0329

## Chunk
- Chunk ID: `X44-0329`
- Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; compared against `r43` and upstream `dev-qubes` HEAD `119f9b8f47a2`)
- Class: `BOOT` (confirmed; `0` class changes)
- Files: `xen/arch/x86/dom0_build.c:1-666` (16 functions), `xen/arch/x86/e820.c:1-693` (14 functions)

## Counts
- Total functions: 30
- `unreachable`: 29 (all confirmed `BOOT`-only `__init` functions freed by `init_done()` before dom0 runs or any guest exists)
- `lead`: 1 (`code-note`, not security)
- `clean`: 0
- `not-built`: 0
- Class changes: 0

## Leads
- `X44-0329-01` (`xen/arch/x86/e820.c:549`, `e820_add_range`, `code-note`, not security): prepending an adjacent same-type range updates `ei[i].addr = s` without increasing `ei[i].size += e - s`, silently truncating the tail of the existing E820 entry (same bug pattern fixed upstream for `pvh_add_mem_range()` in commit `5dbe9edbbffc`, still unfixed in `e820_add_range()` in `r43`, `r44`, and upstream `119f9b8f47a2`). Ratings: `defect: medium`, `trigger under Qubes defaults: low`.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0329 LEDGER.tsv`: `OK X44-0329 rows=30` (exit 0).

## Models used
- Source review, class check, ledger, and deliverable notes: `ai-gateway/gemini/gemini-4-neon` (verified from session transcript; no refusal fallbacks occurred).
