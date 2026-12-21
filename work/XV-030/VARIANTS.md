# XV-030: similar code

For every lead I didn't refute (20 of 23), I ran `xenidx.py similar` on the lead's function and two `xenidx.py query` runs describing its pattern, all on tree r43 with `-k 15` (60 runs; the model was loaded once, `Qwen/Qwen3-Embedding-0.6B` as in `xenidx.py`, on aws2). Where the index can't see a pattern, I also grepped r43: every `x86_emul_pagefault()` call, every use of `pci_cf8`, every caller of `check_get_page_from_gfn()` and of `do_page_walk()`, every `FLUSH_CACHE` user, and every early return in `grant_table.c`. Four locations are new relative to these lanes' leads. The table after them lists what each run turned up.

## LEAD V-030-01 | xen/arch/x86/pv/emul-priv-op.c:1347 | privileged-op emulation accepts a code descriptor with both L and D/B set
VERDICT V-030-01: duplicate XSA-551 (the pv_emulate_privileged_op() hunk of staging 2bd1a40c2a34, stable-4.19 43da705865dd)

`pv_emulate_privileged_op()` reads the CS descriptor (1347-1352) and derives `addr_size` with L tested first (1364), so a descriptor with L and D/B both set is taken as 64-bit code. XSA-551's commit message notes that a PV64 guest can write such a descriptor although hardware refuses to load it into CS, so Xen's check has to refuse it too. The effect is a decode mode the guest's own CPU wouldn't use, for the guest's own instruction. Staging refuses that combination (staging 1342-1418, part of XSA-551). r44 and dev-qubes still have the r43 code. Under Qubes defaults: dom0 and the stub domains.

## LEAD V-030-02 | xen/arch/x86/x86_64/mm.c:60 | do_page_walk() reads another vCPU's live page tables without references
VERDICT V-030-02: code-note

`do_page_walk()` (60-110) follows `v->arch.guest_table` with `map_domain_page()` and only `mfn_valid()` checks, the same pattern as X43-0031-01. Its callers are `show_guest_stack()` (`traps.c:297`) and `compat_show_guest_stack()` (`traps.c:222`, PV32 only, not reachable in this build), for a vCPU that isn't current. They are reached through `vcpu_show_execution_state()` from the debug keys (`common/keyhandler.c:214, 244`). The HVM caller (`hvm/hvm.c:1740`) stops early because `show_guest_stack()` returns for HVM vCPUs (269). So only dom0 or the console can start it; a second vCPU of the dumped PV domain could then race it as in X43-0031-01.

## LEAD V-030-03 | xen/common/grant_table.c:1759 | unmap_and_replace() copies the same uninitialised status
VERDICT V-030-03: duplicate X43-0034-02

`unmap_and_replace()` initialises `done`, `dev_bus_addr`, `rd` and `mfn` but not `status` (1748-1756), copies `common->status` after `unmap_common()` (1759), and `gnttab_unmap_and_replace()` writes it to the guest (1781). On `unmap_common()`'s crash path this is the same two-byte stack copy as X43-0034-02. `GNTTABOP_unmap_and_replace` is PV-only (it isn't in `hvm_grant_table_op()`'s list). Setting `status` on that path in `unmap_common()` fixes both entry points; one lab test for X43-0034-02 covers this one too.

## LEAD V-030-04 | xen/arch/x86/hvm/emulate.c:483 | hvmemul_acquire_page() sends -EPERM to ASSERT_UNREACHABLE()
VERDICT V-030-04: duplicate V-PILOT-01 (XV-PILOT-C, r44 copy at emulate.c:506; tracker kit work/XK-e2e2/kits/03-gnttab-eperm)

The r43 copy of V-PILOT-01: the switch on `check_get_page_from_gfn()` (473-488) has no `-EPERM` case, and `hvmemul_do_io_addr()` acquires the adjacent page with no type check (541). The effect is an assertion in debug builds only; the release build returns `X86EMUL_UNHANDLEABLE`. The other callers of `check_get_page_from_gfn()` (`altp2m.c:62`, `hvm.c:2741`, `memory.c:1976`, `domain.c:1572`) treat any error as failure, and `argo.c:1422` isn't built.

## Runs and the hits I read

| Lead | `similar` on | Query themes | Hits read (top 8 of each run) | Result |
|---|---|---|---|---|
| X43-0027-01 | `pv_emulate_sw_interrupt` | emulation context without policy or address size; decode from the CS descriptor | `pv_emulate_privileged_op`, `insn_fetch`, `x86_decode_insn`, `ptwr_emulated_insn_fetch`, `svm_emul_swint_injection`, `decode_vmx_inst` (HVM contexts set both fields) | V-030-01; `emul-gate-op.c` has the NULL-policy gap too but isn't built (`CONFIG_PV32` off, scope.tsv class NB) |
| X43-0027-03 | `guest_io_okay` | fault address from the wrong length after a partial copy | `read_io`, `write_io`, `guest_io_read`, `admin_io_okay`, `ioport_access_check`, the #PF injectors | none: every other `x86_emul_pagefault(..., addr + n - rc)` uses the length it copied (`emul-priv-op.c:659, 727, 1305`, `ro-page-fault.c:43, 58, 106`) |
| X43-0027-04 | `pci_cfg_ok` | field read several times between check and use; 0xcf8/0xcfc access | XSM hooks, `pci_conf_write_intercept`, `mmcfg_intercept_write`, `rcu_lock_*` helpers | none: HVM reads its 0xcf8 value once (`hvm/io.c:309, 340`, `hvm/ioreq.c:267`) |
| X43-0028-02 | `pv_ro_page_fault` | 64-bit code segment assumed; fixed address and stack size | `mmio_ro_do_page_fault` (same context, hardware domain only), `ptwr_*`, `pv_emulate_privileged_op` | V-030-01 |
| X43-0028-03 | `ptwr_emulated_insn_fetch` | zero-length fetch succeeds; zero-length guest copy | `insn_fetch` (refuses 0), `hvmemul_insn_fetch` (checks the target), the mmio_ro and mmcfg ops (use this same hook, hardware domain only) | none |
| X43-0031-01 | `show_page_walk` | walk from CR3 of tables another vCPU can change; diagnostic dumps | `do_page_walk`, AMD and VT-d page-table dumps (debug keys, Xen-owned tables), nested walkers (nested virtualisation is off) | V-030-02 |
| X43-0032-01 | `create_grant_p2m_mapping` | error after the p2m entry was written | `replace_grant_p2m_mapping` (patch 510 present), `create_grant_pv_mapping`, `set_typed_p2m_entry`, `set_identity_p2m_entry`, `p2m_add_page` | none: the others aren't grant types, and the IOMMU failures crash the domain there too |
| X43-0033-01, -02, -04 | `map_grant_ref`, `reduce_status_for_pin` | pointer into a grant entry reused after a version change; ignored removal error | `unmap_common`, `release_grant_for_copy`, `acquire_grant_for_copy`, `_set_status_v1/v2`, `gnttab_unpopulate_status_frames` | none new: the v2 status paths are unreachable with patch 1015 |
| X43-0033-03 | `grant_map_exists` | continuation value used as an index | continuation helpers, `array_index_mask_nospec` | none: no other continuation value indexes a Xen array in these files |
| X43-0033-05 | `get_paged_frame` | ASSERT_UNREACHABLE for a value the callee returns | `check_get_page_from_gfn`, `p2m_get_page_from_gfn`, `get_page_from_mfn*`, `map_domain_gfn` | V-030-04 |
| X43-0034-01 | `unmap_common` | field read twice, one copy checked | `unmap_grant_ref`, `unmap_common_complete`, `gnttab_release_mappings` (dying domain, no concurrent user) | none |
| X43-0034-02 | `gnttab_unmap_grant_ref` | status not set on an error path, then copied out | `unmap_and_replace`, `map_grant_ref` (all six returns set `status`, 1032-1334), `_set_status*` | V-030-03 |
| X43-0035-01, -02 | `_cache_flush` | full-page flush from an unaligned pointer; missing put_page | `flush_area_local`, `cache_flush`, `cache_op`, `hvmemul_cache_op`, `page_get_owner_and_reference` users | none: every other `FLUSH_CACHE` user passes no address (wbinvd) |
| X43-0035-03 | `gnttab_set_version` | state checked before the lock | `gnttab_get_version` (read only), `gnttab_setup_table` (checks under the lock), lock helpers | none |
| X43-0036-01, -02 | `gnttab_acquire_resource` | frame numbers returned after the unlock; unclamped index | `_acquire_resource`, `acquire_vmtrace_buf` (no array, arithmetic only), `gnttab_get_*_frame_mfn` (use `array_index_nospec`) | none |
| X43-0036-03 | `gnttab_map_frame_begin` | 64-bit index narrowed to 32 bits | `gnttab_get_status_frames`, `get_level_index`, `vm_index`, `guest_l*e_get_gfn` | none |

The raw run outputs are in `variants/` next to this file (`<lead>-similar.tsv`, `<lead>-query1.tsv`, `<lead>-query2.tsv`; the first line of each is the command).
