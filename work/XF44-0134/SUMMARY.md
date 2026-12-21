# XF44-0134 Summary — `xen/common/page_alloc.c:1-1484` (`r44`)

## Counts

| Metric | Count |
|---|---:|
| Total functions in chunk `X44-0134` | 24 |
| `clean` | 11 |
| `lead` | 2 |
| `unreachable` | 11 |
| `not-built` | 0 |
| Total leads in `FINDINGS.md` | 2 |

- **`clean` (11):** `domain_adjust_tot_pages`, `check_low_mem_virq`, `page_list_add_scrub`, `scrub_one_page`, `poison_one_page`, `check_one_page`, `check_and_stop_scrub`, `get_free_buddy`, `init_free_page_fields`, `node_to_scrub`, `scrub_continue`.
- **`lead` (2):** `alloc_heap_pages`, `scrub_free_pages`.
- **`unreachable` (11):**
  - 6 boot-only `__init` functions freed after boot: `parse_bootscrub_param`, `bootmem_region_add`, `bootmem_region_zap`, `init_boot_pages`, `alloc_boot_pages`, `setup_low_mem_virq`.
  - 5 dom0 `XSM_PRIV` sysctl/domctl/platform_op or hardware-MCE-only functions: `avail_heap_pages`, `domain_set_outstanding_pages`, `get_outstanding_claims`, `init_node_heap`, `reserve_offlined_page`.

## Leads by Confidence

| Lead ID | Location | Defect Rating | Trigger under Qubes Defaults | Summary |
|---|---|---|---|---|
| `X44-0134-01` | `xen/common/page_alloc.c:1106` | `high` | `high` | `alloc_heap_pages()` skips `accumulate_tlbflush()` when `MEMF_no_tlbflush` is set (`populate_physmap()` during `!d->creation_finished`) and immediately calls `init_free_page_fields(&pg[i])`, which zeroes `u.inuse.type_info` and overwrites union-shared `u.free.need_tlbflush` with `false`. `populate_physmap()` therefore never calls `filtered_flush_tlb_mask()`, leaving stale PV64 stub-domain writable hardware TLB entries live across new domain creation (and permanently dropping `need_tlbflush` if unassigned `MEMF_keep_scrub` pages are freed from `stash_allocation()`). Present in both `r44` and `r43` because `XSA-511` (`ed7e656e6c18`, which removed `MEMF_no_tlbflush`) was excluded from Qubes builds. |
| `X44-0134-02` | `xen/common/page_alloc.c:1402` | `high` | `medium` | `scrub_free_pages()` (`1402-1408`) scrubs dirty free pages and clears `PGC_need_scrub` without flushing stale PV64 TLB entries, and `alloc_heap_pages()` (`1111-1147`) runs `scrub_one_page()` and `check_one_page()` ahead of `filtered_flush_tlb_mask()` (`XSA-511` / `CVE-2026-79603`, absent in both `r44` and `r43`). Under default Qubes settings (`bootscrub=idle`), a PV64 stub domain with a stale writable foreign TLB entry to a dying target HVM domain (`d->is_dying` sets `scrub = true`) can dirty pages after scrubbing; under `bootscrub=on` (`CONFIG_SCRUB_DEBUG=y` is compiled into Qubes Xen), `check_one_page()` hits `BUG_ON(ptr[i] != SCRUB_PATTERN)` and panics the host. |

## `scope.tsv` Reachability Check

- Class `G` for `xen/common/page_alloc.c` holds: HVM/PVH qubes, PV64 stub domains, and PCI-passthrough driver domains (`sys-net`, `sys-usb`) reach 13 of the 24 functions in lines `1-1484` via `XENMEM_*` hypercalls, `GNTTABOP_transfer`, page frees, and idle-loop background scrubbing.
- Imprecisions in `scope.tsv`'s generic memory-ops template note for lines `1-1484`: `XENMEM_access_op`, `altp2m`, and `nested p2m` do not call into `page_alloc.c:1-1484`, whereas `GNTTABOP_transfer` (`grant_table.c:2431, 2457` -> `domain_adjust_tot_pages`) and `idle_loop` (`arch/x86/domain.c:169` -> `scrub_free_pages`) do; the remaining 11 functions in `page_alloc.c:1-1484` are `__init` boot-only (`BOOT`) or `XSM_PRIV`/MCE-only (`D0`).

## Non-Security / Dom0-Only Observation Noted During Review

- In `reserve_offlined_page()` (`xen/common/page_alloc.c:1244-1259`, reachable only via dom0 `XSM_PRIV` `XEN_SYSCTL_page_offline_op` or hardware MCE `mcaction.c:53`), removing an `offlined` page from a free buddy decrements `avail[node][zone]` and `total_avail_pages` without clearing `PGC_need_scrub` or decrementing `node_need_scrub[node]` (after `free_heap_pages()` at `1578` incremented `node_need_scrub[node]` for the whole `1 << order` block), leaving `node_need_scrub[node]` permanently elevated so idle CPUs repeatedly enter and scan empty freelists in `scrub_free_pages()`. Not guest-triggerable.

## Models Used (from Session Transcripts)

- **Attempt 1 (`attempt-1/out.jsonl`, source review and `LEDGER.tsv` rows 1-19):** `ai-gateway/gemini/gemini-4-neon` (primary, 141 assistant messages), with retry/fallback turns on `ai-gateway/gemini/gemini-4-carbon` (30 assistant messages) and `ai-gateway-anthropic/claude-opus-5-5` (27 assistant messages during late retry errors before termination).
- **Attempt 2 (resumed session, `LEDGER.tsv` rows 20-24, XSA/git history & tracker duplicate checks, `r43` comparison, `xenidx.py` variant search, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):**
  - `LEDGER.tsv` rows 20-24 (`alloc_heap_pages`, `reserve_offlined_page`, `node_to_scrub`, `scrub_continue`, `scrub_free_pages`) and initial bug-class / XSA-511 git history & tracker checks: `ai-gateway/gemini/gemini-4-neon`.
  - `r43` tree comparison, `xenidx.py` variant verification, Qubes default config verification, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `ledger_check.py` verification, and `STATUS`: `ai-gateway/gemini/gemini-4-carbon` (automatic retry fallback after `ai-gateway/gemini/gemini-4-neon` failed mid-session).
