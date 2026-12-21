# Summary for Lane XF44-0094 (Chunk X44-0094)

- **Chunk:** `X44-0094` | tree `r44` | class `G` | `xen/arch/x86/pv/grant_table.c:1-333` (333 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0094 LEDGER.tsv` -> `OK X44-0094 rows=4` (exit 0), with monotonic per-function `LEDGER.times`.

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 4 |
| `clean` | 2 (`grant_to_pte_flags`, `steal_linear_address`) |
| `lead` | 2 (`create_grant_pv_mapping`, `replace_grant_pv_mapping`) |
| `unreachable` | 0 |
| `not-built` | 0 |
| Total leads in `FINDINGS.md` | 3 |

## Scope Note Correction (`scope.tsv`)

`scope.tsv` describes `xen/arch/x86/pv/grant_table.c` as "used by every qube and by its backends". In `xen/arch/x86/include/asm/grant_table.h:21-23,30-32`, this file is called only when `!paging_mode_external(current->domain)`. Under Qubes OS defaults, HVM and PVH qubes (including HVM driver domains `sys-net` and `sys-usb`) use external paging and route to `xen/arch/x86/hvm/grant_table.c`; only PV64 Linux stubdomains (`LIBXL_DOMAIN_TYPE_PV`, untrusted) and PV64 `dom0` (trusted) execute `pv/grant_table.c` directly.

## Leads by Confidence

1. **`X44-0094-01` — `xen/arch/x86/pv/grant_table.c:122`** (`defect: high`, `trigger under Qubes defaults: medium`): `create_grant_pv_mapping()` overwrites an existing L1 PTE and calls `put_page_from_l1e(ol1e, currd)` without flushing `currd->dirty_cpumask`. When `ol1e` maps a foreign PV domain's page writable (`_PAGE_RW`), `put_page_and_type()` drops `PGT_writable_page` to `0` while `currd` retains a live writable TLB entry (surviving hypercall return even with `max_vcpus = 1` on AMD/Intel `RDCL_NO` without XPTI and on Intel XPTI with default `opt_pcid = PCID_XPTI` setting `X86_CR3_NOFLUSH`). Because `_get_page_type()` (`xen/arch/x86/mm.c:3050`) flushes only `page_get_owner(page)->dirty_cpumask`, two colluding PV64 stubdomains (e.g., `sys-net-dm` and `sys-usb-dm`, `CONFIG_XSM=n`) can promote the page to a validated `PGT_l1_page_table` while the mapper retains a live writable TLB entry to modify it directly. Same root bug also affects `put_page_from_l1e()` callers `mod_l1_entry:2255`, `demote_l1_table:1856`, and `ptwr_emulated_update:212`, and exists identically in `r43` and newest upstream (`dev-qubes`).
2. **`X44-0094-02` — `xen/arch/x86/pv/grant_table.c:320`** (`defect: high`, `trigger under Qubes defaults: low`): On error after `steal_linear_address()`, `replace_grant_pv_mapping()` calls `put_page_from_l1e(nl1e, currd)` inside `gnttab_unmap_and_replace()`'s 32-entry batch loop before `gnttab_flush_tlb(current->domain)` at `xen/common/grant_table.c:1788`, dropping `PGT_writable_page` on a stolen foreign writable PV PTE before TLB flush. Refutes the earlier dismissal in `verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:124` (which assumed `_put_page_type`'s `tlbflush_timestamp` mitigated it, overlooking `_get_page_type()` flushing only `page_owner->dirty_cpumask`). Rated `low` under Qubes defaults because `gnttab_unmap_and_replace:1788` flushes before returning to guest mode, requiring `>= 2` vCPUs in the calling PV64 domain, whereas Qubes PV64 stubdomains default to `max_vcpus = 1` (`libxl_dm.c:2085`). Same code in `r43` and newest upstream.
3. **`X44-0094-03` — `xen/arch/x86/pv/grant_table.c:227`** (`defect: high`, `trigger under Qubes defaults: low`): `replace_grant_pv_mapping()` executes `ASSERT_UNREACHABLE()` at `:227` on misaligned `addr` with `GNTMAP_contains_pte` (and at `:245` on >32-bit `addr` for PV32) based on the false comment at `:211` that `addr` comes from Xen's `active_entry` tracking, whereas `unmap_grant_ref()` (`common/grant_table.c:1684`) and `unmap_and_replace()` (`:1750`) pass guest-controlled `op->host_addr` verbatim. Causes a 1-hypercall host panic from any single PV64 guest on `CONFIG_DEBUG=y` builds; rated `low` under Qubes defaults because Qubes ships release Xen (`# CONFIG_DEBUG is not set`, `# CONFIG_PV32 is not set`), where `ASSERT_UNREACHABLE()` compiles out and `:228` safely returns `GNTST_general_error`. Same code in `r43` and newest upstream.

## Model Record (from Session Transcript)

- Source review, function-by-function ledger audit, bug-class pass (`a`-`l`), `r43`/upstream/tracker duplicate checks, `xenidx.py` variant analysis, and report drafting (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; verified from `PI_SESSION_FILE`, no refusal fallbacks occurred). No subagents were spawned; no fix patches or public prose were written.
