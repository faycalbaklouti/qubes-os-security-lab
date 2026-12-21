# Summary — XF44-0266

## Scope

- **Chunk:** `X44-0266`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` patch queue)
- **Files (654 lines, 17 functions):**
  - `xen/arch/x86/cpu/mcheck/amd_nonfatal.c:1-234` (3 functions)
  - `xen/arch/x86/cpu/mcheck/barrier.c:1-59` (5 functions)
  - `xen/arch/x86/cpu/mcheck/intel-nonfatal.c:1-86` (3 functions)
  - `xen/arch/x86/cpu/mcheck/mcaction.c:1-146` (2 functions)
  - `xen/arch/x86/cpu/mcheck/mce-apei.c:1-129` (4 functions)
- **r43 and upstream comparison:** `amd_nonfatal.c`, `barrier.c`, and `mcaction.c` are byte-identical in `r43`, `r44`, and upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`). `intel-nonfatal.c` differs from `r43` only in its SPDX comment line (`0710b38921`). `mce-apei.c` differs from `r43` by using `offsetof()` (`f4df6d3511`), and upstream `dev-qubes` additionally removed the dead `#ifndef NDEBUG` functions (`c6bd6cd2db`).
- **Initial class:** `D0`
- **Final class:** `D0` (`0` class changes)

## Counts

- **Total functions:** 17
- **clean:** 0
- **lead:** 1 (`code-note`, not security)
- **unreachable:** 13 (`11` dom0/hardware/unused, `2` boot only `__init`)
- **not-built:** 3 (`#ifndef NDEBUG` in `mce-apei.c`, `# CONFIG_DEBUG is not set`)
- **Leads filed:** 1 (`0` security, `1` `code-note`)
- **Class changes:** 0

## Leads

| ID | Location | Kind | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0266-01` | `xen/arch/x86/cpu/mcheck/mcaction.c:84` | `code-note` | `high` | `low` | `mc_memerr_dhandler()` guards `rcu_lock_domain_by_id(bank->mc_domid)` only with `ASSERT(d)` (no-op under `NDEBUG`), causing a ring-0 NULL pointer dereference in `unmmap_broken_page(NULL, ...)` deterministically on low-1 MiB `E820_RAM` `dom_io` (`DOMID_IO`) frames and on an Intel LMCE race with `domain_destroy()`. |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0266 LEDGER.tsv`: `OK X44-0266 rows=17` (exit code 0)

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0266--/2026-12-21T06-24-44-922Z_01a29746-1f7a-7879-b4ae-9f2c8af75986.jsonl`):

- **Discovery, caller/config tracing, and class check:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Per-function source audit and memory-safety analysis:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Upstream/r43/XSA/tracker duplicate and variant checks:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger, deliverable writing, and `ledger_check.py` verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
