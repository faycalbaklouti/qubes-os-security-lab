# Summary: Chunk X43-0013 (`xen/common/xenoprof.c:1-977`, tree `r43`)

## Function Verdict Counts

- Total functions: 27
- `clean`: 11
- `lead`: 11 (covering 10 distinct defects in `FINDINGS.md`)
- `unreachable`: 5
- `not-built`: 0
- `ledger_check.py`: `OK X43-0013 rows=27`

## `scope.tsv` Reachability Corrections

`scope.tsv` says `xenoprof_op` is gated by xenoprof's active and passive domain lists and does not restrict domain type. In `r43`:
1. `xen/include/hypercall-defs.c:269` enables `xenoprof_op` only for `pv32` (`compat`) and `pv64` (`do`), with `-` for `hvm32` and `hvm64`. With `# CONFIG_PV32 is not set` in Qubes 4.3 `r43/xen/.config`, HVM and PVH qubes cannot call `xenoprof_op`, and `compat_xenoprof_op` / `compat_oprof_op_get_buffer` are unreachable; only **PV64 domains** (Qubes PV64 device-model stub domains `sys-net-dm`, `sys-usb-dm`, and every HVM qube's stubdom, plus dom0) reach `do_xenoprof_op()`.
2. `XENOPROF_init`, `XENOPROF_get_buffer`, and `xenoprof_reset_buf()` inside `XENOPROF_enable_virq` are **not** gated by `active_domains[]` or `passive_domains[]`; any unprivileged PV64 domain reaches them with zero dom0 setup.

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

### High defect, High trigger under Qubes defaults (New — highest priority)
- **`X43-0013-01`** (`xen/common/xenoprof.c:193`): Race between `share_xenoprof_page_with_guest()` and concurrent `put_page()` / `free_domheap_pages()` reachable from any compromised PV64 stub domain under Qubes OS 4.3 defaults via `XENOPROF_get_buffer` (`NONPRIV_OP`) + grant map/unmap + `XENMEM_decrease_reservation` (no dom0 xenoprof usage required). Causes Xen hypervisor NULL pointer dereference at `free_domheap_pages()` (`xen/common/page_alloc.c:2505`, widened across `cleanup_page_mappings()` by premature `page_set_owner(page, NULL)` before `-EBUSY`) and `d->xenpage_list` doubly-linked-list corruption leading to an out-of-bounds write at `pdx_to_page(PAGE_LIST_NULL)->list.prev` (`xen/include/xen/mm.h:367`). Not previously reported in `/srv/qubes-lab/tracker` (earlier reviews missed `XENMEM_decrease_reservation` dropping `_PGC_allocated` on PV64 xenoprof xenheap pages). Also flagged a related variant in `xen/common/grant_table.c:1882-1902` (`gnttab_unpopulate_status_frames`).

### Medium defect, High trigger under Qubes defaults (Duplicates of existing tracker items)
- **`X43-0013-02`** (`xen/common/xenoprof.c:167`): Unratelimited bare `printk()` in `xenoprof_reset_buf()` directly reachable in a tight loop from any PV64 stub domain via `XENOPROF_enable_virq` line `848` (incomplete XSA-152 fix). Duplicate of tracker Advisory 45 (`advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md`, Patch `0003`).
- **`X43-0013-03`** (`xen/common/xenoprof.c:756`): Unprivileged `XENOPROF_get_buffer` permanently acquires global `PMU_OWNER_XENOPROF` without active-domain check or error rollback and allocates up to 32 unaccounted xenheap pages (128 KiB), returning `__pa(rawbuf)`. Duplicate of tracker `proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md`.

### High defect, Low trigger under Qubes defaults (New — requires non-default dom0 xenoprof or `nvcpu >= 4096`)
- **`X43-0013-04`** (`xen/common/xenoprof.c:218`): Deterministic Xen host `BUG_ON(page_get_owner(page) != current->domain)` crash in `unshare_xenoprof_page_with_guest()` reachable via `XENOPROF_disable_virq` after partial `-EBUSY` in `share_xenoprof_page_with_guest()` or passive-to-active transition without `get_buffer` (requires dom0 to add the domain to `active_domains[]`).
- **`X43-0013-07`** (`xen/common/xenoprof.c:283`): Signed underflow and unsigned wrap of `max_max_samples` to `0xffffffffU` in `alloc_xenoprof_struct()` when `nvcpu >= 4096` (valid under `MAX_VIRT_CPUS = 8192`), disabling the `max_samples` clamp and causing xenheap out-of-bounds writes in `rawbuf` initialization (Qubes PV64 stubdoms have `max_vcpus = 1`).

### Medium defect, Low trigger under Qubes defaults (New — requires dom0 xenoprof session)
- **`X43-0013-05`** (`xen/common/xenoprof.c:698`): Post-XSA-313 commit `7f6a6e8c0a` moved `domain_type = XENOPROF_DOMAIN_IGNORED` before `share_xenoprof_page_with_guest()`, allowing a profiled PV64 domain to bypass `XENOPROF_disable_virq`'s `XENOPROF_PROFILING` check and prematurely call `release_pmu_ownership(PMU_OWNER_XENOPROF)` (or silence passive profiling).
- **`X43-0013-06`** (`xen/common/xenoprof.c:374`): Missing `active_ready[ind]` guards in `set_active()` / `reset_active()` allow `activated` inflation or unsigned underflow (`0 -> 0xffffffffU`), and `reset_active()`, `reset_active_list()`, and `XENOPROF_shutdown` leak `get_domain()` references for unready `active_domains[]` entries.
- **`X43-0013-08`** (`xen/common/xenoprof.c:264`): `alloc_xenoprof_struct()` error paths call `xfree(d->xenoprof)` before `d->xenoprof = NULL` while lockless NMI `is_active()` / `is_passive()` can fire on `current->domain`.
- **`X43-0013-09`** (`xen/common/xenoprof.c:508`): Dom0-only bug in `add_passive_list()`: `__copy_to_guest()` failure calls `put_domain(d)` without unsharing `d->xenoprof->rawbuf` from `current->domain`, enabling `free_xenoprof_pages(d)` UAF on domain destroy.

### Low defect, Low trigger under Qubes defaults (New — requires dom0 active xenoprof with backtrace)
- **`X43-0013-10`** (`xen/common/xenoprof.c:610`): `xenoprof_log_event()` passes unvalidated guest-writable `event_head`/`event_tail` into `xenoprof_buf_space()` (signed integer overflow UB and double fetch before `xenoprof_add_sample()`) and invokes `xenoprof_backtrace()` even if `xenoprof_add_sample()` failed at line `625`.

## Upstream & `r44` Status

Upstream Xen removed xenoprof completely in commit `69e8aaf9cc` ("xen: Drop xenoprofile support", Jan 2026), so `r44` (Xen 4.22.0) does not contain `xen/common/xenoprof.c`. Qubes OS 4.3 (`r43`, Xen 4.19.6-9) still builds `CONFIG_XENOPROF=y` (`qubes-vmm-xen/config:82`). Setting `# CONFIG_XENOPROF is not set` in `qubes-vmm-xen` `release4.3` eliminates all 10 leads simultaneously (as already recommended by tracker Advisory 45 and `EXP-U26`, now strengthened by the high-impact `X43-0013-01` guest-to-host crash and memory corruption race).

## Model Record (from session transcript)

- Source review, per-function ledger, bug-class checklist, variant queries, duplicate checks, and write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant messages in session `01a296f8-0129-7e1a-b75a-21fb31bab6c3`; no refusal fallbacks, no subagents, no code patches or external prose written).
