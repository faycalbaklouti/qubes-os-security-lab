# EXP-U19-01: Xen `ioreq_server_alloc_pages()` frees guest GFN-mapped RAM page on `-EPERM` while leaving it mapped writable in target EPT/IOMMU

## Summary
When a device-model stubdomain maps an IOREQ server through the legacy GFN interface (`XEN_DMOP_get_ioreq_server_info`) and then calls `XENMEM_acquire_resource(XENMEM_resource_ioreq_server)` on the same server, `ioreq_server_alloc_mfn(s, false)` sees `!gfn_eq(iorp->gfn, INVALID_GFN)` and returns `-EPERM`. However, `ioreq_server_alloc_pages()` (`xen/common/ioreq.c:467-480`) unconditionally calls `ioreq_server_free_mfn(s, false)` whenever `rc != 0`.

`ioreq_server_free_mfn()` unmaps `s->ioreq.va`, zeroes `s->ioreq.page` and `s->ioreq.va` (leaving `s->ioreq.gfn` set to the guest GFN), clears `_PGC_allocated` via `put_page_alloc_ref(page)` (`count_info` `2 -> 1`), and drops the helper reference via `put_page_and_type(page)` (`count_info` `1 -> 0`), calling `free_domheap_page(page)`. Because the server was not enabled, `hvm_remove_ioreq_gfn()` never removed the GFN from the target HVM domain's P2M. The host physical frame returns to Xen's free domheap while remaining mapped read-write (`p2m_ram_rw`) in the target HVM guest's hardware EPT/NPT and IOMMU tables. Subsequent `destroy_ioreq_server()` is a silent no-op on `s->ioreq` because `destroy_ring_for_helper()` checks `if ( va != NULL )` (`xen/common/memory.c:2053`). Alternatively, if `set_ioreq_server_state(enabled=1)` is called while `s->ioreq.gfn != INVALID_GFN` and `s->ioreq.page == NULL`, `hvm_remove_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:182`) dereferences `page_to_mfn(NULL)` in Ring -1.

This path is distinct from tracker advisory `00a` (`qubes-issues#11325`, `hvm_add_ioreq_gfn()` P2M re-insertion after `XENMEM_decrease_reservation`). Applying `11325-xen-419-ioreq-p2m-uaf.patch` / `staging-01-ioreq-p2m-uaf.diff` leaves `ioreq_server_alloc_pages()` untouched.

## Threat Model & Affected Configuration
- Attacker: Compromised PV device-model stubdomain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube's `*-dm` stubdomain).
- Configuration: Default Qubes OS R4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, `CONFIG_IOREQ_SERVER=y`) and upstream `xen.git` `staging` (`fd1959f8f6f5`).
- Reachability under `# CONFIG_XSM is not set`: `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363`) and `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`memory.c:1430`) both allow `curr_d->target == d` (`xen/include/xsm/dummy.h:93-95`), and `arch_acquire_resource_check(currd)` (`p2m-basic.c:224`) returns `true` for PV stubdomains (`is_pv_domain(currd)`).
- Boundary crossed: PV stubdomain (`XSM_DM_PRIV`) -> Ring -1 Xen domheap / host physical RAM isolation.

## Fix Design Trade-offs & Chosen Patch
- Option A (chosen): In `ioreq_server_alloc_pages()`, invoke `ioreq_server_free_mfn(s, false)` only inside the `!rc` branch when the second allocation (`ioreq_server_alloc_mfn(s, true)`) fails, and add `ASSERT(gfn_eq(iorp->gfn, INVALID_GFN))` in `ioreq_server_free_mfn()`. Minimal (7 lines), matches `arch_ioreq_server_map_pages()` semantics, zero ABI change.
- Option B (rejected): Check `gfn_eq(iorp->gfn, INVALID_GFN)` inside `ioreq_server_free_mfn()` and return early. Masks caller logic errors instead of enforcing the invariant that `free_mfn` is never called on GFN-backed pages.

## Verification & Evidence Tier
- Stock vs patched binary verification (`poc/objdump-ioreq_server_get_frame-stock-debugn.txt` vs `poc/objdump-ioreq_server_get_frame-patched-debugn.txt`): in `stock-debugn`, `jne 0xffff82d04022d5a3` jumps straight from a failed `ioreq_server_alloc_mfn(s, false)` into `call ioreq_server_free_mfn`; in `patched-debugn`, `jne 0xffff82d04022d589` jumps straight to `_rspin_unlock`, calling `ioreq_server_free_mfn(s, false)` only if the second `ioreq_server_alloc_mfn(s, true)` at `0xffff82d04022d5c8` fails.
- Source-bound ASAN/UBSAN unit verification (`poc/verify_exp_u19_unit.c`, `poc/unit_asan_ubsan.log`): `RC=0` with `ASAN_OPTIONS=detect_leaks=1`.
- Live nested-Xen post-fix QA & regression (`poc/patched-debugn-dom0.log`, `poc/patched-debugy-dom0.log`, `poc/patched-debugy-serial.log`): non-control PV64 stubdomain (`u19-pv-stub`, `set_target` to HVM `domid=1`) verified normal `acquire_resource` lifecycle (`PASS 1`) and verified `create -> get_info (gfn=0xfeff0) -> acquire_resource` returns `acq_rc=-1` (`-EPERM`) with `pages_before=32752 == pages_after=32752 == pages_final=32752`, `mem_type=0` (`HVMMEM_ram_rw`), and clean `enable -> disable -> destroy` (`PASS 2`) on both `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`.
- Untested scope: no pre-fix live UAF or cross-domain memory overwrite was executed against unpatched Xen (defensive QA scope).
