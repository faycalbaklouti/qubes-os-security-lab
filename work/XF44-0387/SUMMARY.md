# Summary: XF44-0387 (Chunk X44-0387)

## Scope

- Chunk: `X44-0387` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `BOOT`, 220 lines, 3 functions)
- Files:
  - `xen/lib/ctors.c:1-25` (1 function: `init_constructors`)
  - `xen/lib/earlycpio.c:1-145` (1 function: `find_cpio_data`)
  - `xen/lib/parse-size.c:1-50` (1 function: `parse_size_and_unit`)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 3 |
| `unreachable` (`boot only`) | 2 |
| `lead` (boot-only `code-note`, 0 security) | 1 |
| `clean` | 0 |
| `not-built` | 0 |
| Class changes (`BOOT` -> other) | 0 |

## Leads

All 3 functions remain class `BOOT` (no guest, stub domain, or driver domain can reach them or supply inputs under Qubes OS defaults). One boot-only memory-safety defect is recorded in `FINDINGS.md` as a `code-note` lead:

| Lead ID | Location | Kind | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0387-01` | `xen/lib/earlycpio.c:132` | `code-note` | `medium` | `low` | Missing NUL-termination check on CPIO filename in `find_cpio_data()` causes unbounded OOB read past `p + ch[C_NAMESIZE]` and `p + len` in `strlcpy()`/`strlen()` (line 132) and `printk("%s")` (lines 128-130) |

## Freshness and Comparison

- Upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`): all three files (`ctors.c`, `earlycpio.c`, `parse-size.c`) are byte-identical to `r44`.
- `r43` comparison: `xen/lib/ctors.c` and `xen/lib/parse-size.c` are identical; `xen/common/earlycpio.c` in `r43` differs only by the removed `long *nextoff` parameter and contains the same `find_cpio_data()` NUL-termination defect.
- `xsa-history.tsv`: no XSAs recorded for any of the three files (including `xen/common/earlycpio.c`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0387 LEDGER.tsv`: `OK X44-0387 rows=3` (exit 0) on both local `/srv/lanes/XF44-0387/LEDGER.tsv` and remote `aws:/srv/qubes-lab/runs/completion-20261212/XF44-0387/LEDGER.tsv`.
- `FINDINGS.md` `## LEAD` header verified against `wave_status.py` regex `^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|`.

## Models Used (from session transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF44-0387--/2026-12-21T08-04-20-955Z_01a297a1-4f5b-7ab8-b399-1f1bae810018.jsonl`) and `/srv/lanes/XF44-0387/out.jsonl`:

| Step | Model |
|---|---|
| Class check, caller tracing, and full 3-function source audit | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Duplicate search (`git log -L`, `xsa-history.tsv`, tracker) and `xenidx.py` variant check | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |

No refusal fallback model was invoked during this session. No subagents were used. No submitted patches, PR/issue text, or user-facing docs were written.
