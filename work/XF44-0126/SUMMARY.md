# Summary — XF44-0126 (Chunk X44-0126)

Chunk: `X44-0126` | tree `r44` (Xen 4.22.0 + Qubes `main` queue) | class `G` (priority `G06 memory ops`) | 1,113 lines | 34 functions (`xen/arch/x86/mm/paging.c:1-1012`, `xen/arch/x86/mm/physmap.c:1-101`).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 34 |
| `clean` | 13 |
| `lead` | 2 |
| `unreachable` | 18 |
| `not-built` | 1 (`paging_mfn_is_dirty`, `#ifdef CONFIG_SHADOW_PAGING`) |

`ledger_check.py` result: `OK X44-0126 rows=34` (`LEDGER.times` records all 34 functions in source order with 34 distinct monotonic UTC timestamps).

## Leads by Confidence

1. **Higher-confidence trigger under Qubes defaults (new finding, not in tracker):**
   - `X44-0126-01` | `xen/arch/x86/mm/paging.c:742` (`do_paging_domctl_cont`) — `defect: medium`, `trigger under Qubes defaults: high`. Direct hypercall `__HYPERVISOR_arch_1` (`49`), callable by every PVH, HVM, PV64 stub, and driver domain, calls `rcu_lock_domain_by_id(op.domain)` and returns `-ESRCH` before `xsm_domctl(XSM_PRIV, d, &op)` (and executes `__copy_field_to_guest` on `-EPERM`), exposing an active domain-ID existence oracle. Upstream commit `a89ca7890165` (`2026-06-16`) explicitly masked `-ESRCH` as `-EPERM` for unprivileged callers in `do_domctl()` (`xen/common/domctl.c:372`) but missed `do_paging_domctl_cont()`. Still present in `r43`, `r44`, and newest upstream `dev-qubes`. (Note: several non-domctl hypercalls outside this chunk also currently return `-ESRCH` before XSM checks.)

2. **Higher-confidence code defect, lower triggerability under Qubes defaults (already tracked in tracker as Advisory 22 / `H10-02`):**
   - `X44-0126-02` | `xen/arch/x86/mm/physmap.c:47` (`guest_physmap_add_page`) — `defect: high`, `trigger under Qubes defaults: low`. On the PV (`!paging_mode_translate(d)`) path, `set_gpfn_from_mfn()` writes an attacker-supplied GFN into the global `machine_to_phys_mapping[]` array without holding a page reference or verifying page ownership (skipped entirely when `!need_iommu_pt_sync(d)`, and dropped via `put_page_and_type()` before line 47 when `need_iommu_pt_sync(d)` is true). Default user qubes are PVH (taking the locked `p2m_add_page()` path) and default PV64 stub domains have `max_vcpus = 1`, so under Qubes defaults reaching the race requires two cooperating PV64 stub domains via `GNTTABOP_transfer` (`opt_grant_transfer = true`, limited to 32-bit `sha->frame` by Qubes Patch 1015) racing `XENMEM_decrease_reservation` plus reallocation to a victim domain. Already tracked in `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md`; still unpatched in `r43`, `r44`, and newest upstream `dev-qubes`.

## `scope.tsv` Reachability Cross-Check

- `xen/arch/x86/mm/paging.c`: `scope.tsv` omits the direct guest-callable hypercall `do_paging_domctl_cont` (`__HYPERVISOR_arch_1`), which parses guest input and looks up `op.domain` before `xsm_domctl(XSM_PRIV)`. All other domctl/init/dump/mempool functions in `paging.c` are dom0-only or boot-only, `pagetable_dying` is unreachable with `CONFIG_SHADOW_PAGING` off, `paging_update_nestedmode` is unreachable with nested virtualization off, and `set_pfn_logdirty`/`paging_mark_*` return immediately unless dom0 enables `PG_log_dirty`.
- `xen/arch/x86/mm/physmap.c`: `scope.tsv` omits `GNTTABOP_transfer` (`opt_grant_transfer = true`) as a PV caller of `guest_physmap_add_page`/`guest_physmap_remove_page`, and `set_identity_p2m_entry`/`clear_identity_p2m_entry` are boot/dom0-only (`iommu_identity_mapping`), not guest- or driver-domain-reachable.

## Model Disclosure

Verified from session transcript (`PI_SESSION_FILE`):
- Source review, per-function ledger, bug-class checklist, upstream/r43/tracker duplicate checks, variant searches, and internal lane documentation (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred). No submitted code or public prose was written.
