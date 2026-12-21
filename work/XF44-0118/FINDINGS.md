# Findings — X44-0118 (`xen/arch/x86/mm/hap/nested_hap.c`)

Note on reachability under Qubes OS defaults: every function in `xen/arch/x86/mm/hap/nested_hap.c` is reachable only when `nestedhvm_enabled(d)` is true (`d->options & XEN_DOMCTL_CDF_nested_virt`, `xen/arch/x86/include/asm/hvm/nestedhvm.h:28`). Under Qubes OS defaults, `qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly disables `vmx` and `svm`, `libxl` defaults `nested_hvm` to `false` (`tools/libs/light/libxl_create.c:468`), `d->options` is immutable after `domain_create()` (`xen/common/domain.c:898`), and `HVM_PARAM_NESTEDHVM` is deprecated and rejected with `-EINVAL` (`xen/arch/x86/hvm/hvm.c:4166,4442`). All three leads below are real defects in Xen's nested HAP code, with **low** triggerability under Qubes OS defaults (requiring non-default dom0 opt-in to nested virtualization).

## LEAD X44-0118-01 | xen/arch/x86/mm/hap/nested_hap.c:139 | TOCTOU race installs freed/reallocated host MFN into nested_p2m after releasing host p2m lock

- **Path from attacker to line:**
  1. L2 guest running inside an L1 HVM domain with nested virtualization enabled triggers an EPT violation or NPT `#NPF`:
     - Intel VMX: `vmx_vmexit_handler()` -> `ept_handle_violation()` (`xen/arch/x86/hvm/vmx/vmx.c:3928`) -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1807`)
     - AMD SVM: `svm_vmexit_handler()` -> `svm_do_nested_pgfault()` (`xen/arch/x86/hvm/svm/svm.c:1593`) -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1807`)
  2. `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1827-1841`) checks `nestedhvm_enabled(currd) && nestedhvm_vcpu_in_guestmode(curr) && nestedhvm_paging_mode_hap(curr)` and calls `nestedhvm_hap_nested_page_fault()` (`xen/arch/x86/mm/hap/nested_hap.c:148`).
  3. `nestedhvm_hap_nested_page_fault()` calls `nhvm_hap_walk_L1_p2m()` (`nested_hap.c:163`), then `nestedhap_walk_L0_p2m()` (`nested_hap.c:180`).
  4. `nestedhap_walk_L0_p2m()` looks up `L1_gpa >> PAGE_SHIFT` under the host p2m lock (`nested_hap.c:115`) and immediately drops the host p2m lock via `p2m_put_gfn(p2m, gaddr_to_gfn(L1_gpa))` (`nested_hap.c:139`) without taking a page reference on `mfn`.
  5. Concurrently, another vCPU of the same L1 guest invokes `__HYPERVISOR_memory_op` (`XENMEM_decrease_reservation` -> `decrease_reservation()` -> `guest_remove_page()`, `xen/common/memory.c:429-557`, permitted for `DOMID_SELF` via `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` at `memory.c:1592`) or `XENMEM_remove_from_physmap` (`memory.c:1771-1804`) on `L1_gpa >> PAGE_SHIFT`.
  6. `nestedhvm_hap_nested_page_fault()` then acquires `nested_p2m` via `p2m_get_nestedp2m_locked(v)` (`nested_hap.c:229`) and calls `nestedhap_fix_p2m()` (`nested_hap.c:230`) -> `p2m_set_entry()` (`nested_hap.c:92`) with the stale `L0_gpa` and `p2mt_10`.

- **Attacker-controlled state and defect:**
  The L1 guest controls `L1_gpa` (via its L1 EPT/NPT tables), has multiple vCPUs, and can concurrently execute `XENMEM_decrease_reservation` on `L1_gpa >> PAGE_SHIFT` (unmapping it from the host p2m, calling `p2m_flush_nestedp2m(d)`, and dropping its allocation reference so the MFN is returned to the Xen heap).
  ```c
  /* xen/arch/x86/mm/hap/nested_hap.c:115-140 */
      mfn = get_gfn_type_access(p2m, L1_gpa >> PAGE_SHIFT, p2mt, p2ma,
                                0, page_order);
      ...
      rc = NESTEDHVM_PAGEFAULT_DONE;
  direct_mmio_out:
      *L0_gpa = mfn_to_maddr(mfn) + (L1_gpa & ~PAGE_MASK);
  out:
      p2m_put_gfn(p2m, gaddr_to_gfn(L1_gpa));
      return rc;
  ```
  ```c
  /* xen/arch/x86/mm/hap/nested_hap.c:180-233 */
      rv = nestedhap_walk_L0_p2m(p2m, L1_gpa, &L0_gpa, &p2mt_10, &p2ma_10,
                                 &page_order_10, npfec);
      ...
      nested_p2m = p2m_get_nestedp2m_locked(v);
      nestedhap_fix_p2m(v, nested_p2m, *L2_gpa, L0_gpa, page_order_20,
          p2mt_10, p2ma_10);
      p2m_unlock(nested_p2m);
  ```
  Consequences:
  - `shown`: `nestedhap_walk_L0_p2m()` unlocks the host p2m at line 139 before `nestedhvm_hap_nested_page_fault()` acquires `nested_p2m` at line 229 and writes `L0_gpa` into `nested_p2m` at line 230. Neither `get_page()` nor any re-validation of the host p2m entry (or a host-p2m generation counter checked under `nested_p2m` lock) occurs before `nestedhap_fix_p2m()`. Because `nestedp2m_lock` has `MM_LOCK_ORDER_nestedp2m = 8` while `p2m_lock` has `MM_LOCK_ORDER_p2m = 16` (`xen/arch/x86/mm/mm-locks.h:240,267`), `p2m_get_nestedp2m_locked()` cannot be called while holding the host p2m lock, which is why the host p2m lock was dropped early — leaving an unsynchronized window.
  - `shown`: `guest_remove_page()` (`xen/common/memory.c:535-552`) calls `guest_physmap_remove_page()` -> `p2m_remove_page()` -> `p2m_flush_nestedp2m(d)` (which flushes all currently populated `nested_p2m` entries) and then drops `put_page_alloc_ref(page)` and `put_page(page)`. If that completes during the window between `nested_hap.c:139` and `nested_hap.c:229`, `p2m_flush_nestedp2m()` runs *before* vCPU 0 inserts the stale `L0_gpa` into `nested_p2m`.
  - `inferred`: `nestedhap_fix_p2m()` installs a writable (`p2m_ram_rw`) EPT/NPT mapping in `nested_p2m` pointing to an MFN that is no longer owned by the domain and has been freed back to the Xen allocator (or reallocated to Xen heap / dom0 / another domain). Because `nested_p2m` entries hold no page reference (`p2m_entry_modify()` in `asm/p2m.h:1045-1117`), the mapping persists until the next `nested_p2m` flush, giving the L1/L2 guest read/write access to arbitrary reallocated host physical memory (cross-domain / host memory corruption and information leak). The same window also allows bypassing a concurrent L0 host p2m permission downgrade (e.g., `p2m_ram_rw` -> `p2m_ram_ro` or `p2m_access_r` or `p2m_invalid`).

- **Preconditions under Qubes defaults:**
  Requires an HVM domain with `nested_virt` (`XEN_DOMCTL_CDF_nested_virt`) enabled by dom0 and at least 2 vCPUs. Under Qubes defaults, `XEN_DOMCTL_CDF_nested_virt` is off for all qubes (`qubes-core-admin/templates/libvirt/xen.xml:25-27` disables `vmx`/`svm`; `libxl_create.c:468` defaults `nested_hvm` to `false`). No other non-default Xen config is required beyond nested virtualization; `XENMEM_decrease_reservation` on `DOMID_SELF` is permitted to any HVM domain by default.

- **Decisive lab observation:**
  In a multi-vCPU HVM domain created with `nestedhvm = 1`, instrument or delay vCPU 0 between `p2m_put_gfn()` (`nested_hap.c:139`) and `p2m_get_nestedp2m_locked()` (`nested_hap.c:229`) during an L2 nested page fault on `L1_gpa`, while vCPU 1 runs `XENMEM_decrease_reservation` on `L1_gpa >> PAGE_SHIFT` until the backing MFN is freed (`page_get_owner(mfn_to_page(mfn)) == NULL` or reallocated to another domain). Observe that after vCPU 0 resumes, `nested_p2m` contains a present `p2m_ram_rw` entry for `L2_gpa` mapping the freed/reallocated MFN, and L2 reads/writes to `L2_gpa` access that MFN without faulting.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `xen/arch/x86/mm/hap/nested_hap.c` is byte-identical to `r44`. `git log -L 107,141` and `git blame` show `p2m_put_gfn()` at line 139 dates back to `51032ca058e` (2011) and `p2m_get_nestedp2m_locked()` at line 229 to `ec832dddc4c` (2017); not fixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/hap/nested_hap.c` (`-`).
  - Tracker `/srv/qubes-lab/tracker`: grep for `nested_hap`, `nestedhap_`, `nestedhvm_hap_nested_page_fault`, `nestedp2m` returned no advisories or prior findings (only build logs and `XEN-WAVE-SETUP` / `XF44-0067` metadata).

- **Comparison with r43:**
  `r43` (`xen/arch/x86/mm/hap/nested_hap.c:107-231`) has the exact same code and race window (only `mfn_to_maddr(mfn)` vs `(mfn_x(mfn) << PAGE_SHIFT)` at line 137 and `case p2m_access_r_pw:` differ).

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/mm/hap/nested_hap.c:nestedhvm_hap_nested_page_fault` and `xenidx.py query --tree r44 "p2m lookup releases gfn lock before inserting translation into nested or alternate p2m"`.
  - Checked `p2m_altp2m_get_or_propagate()` (`xen/arch/x86/mm/altp2m.c:248-314`) called from `hvm_hap_nested_page_fault()` (`hvm.c:1882-1896`): safe — the caller holds `hostp2m` lock (`get_gfn_type_access(hostp2m, ...)`) across the entire `p2m_altp2m_get_or_propagate()` call (`MM_LOCK_ORDER_p2m = 16 < MM_LOCK_ORDER_altp2m = 40`), only releasing `hostp2m` at `out_put_gfn` (`hvm.c:2060`).
  - Checked `p2m_change_altp2m_gfn()` (`xen/arch/x86/mm/altp2m.c:521-573`): safe — holds both `p2m_lock(hp2m)` and `p2m_lock(ap2m)` across the lookup and update.
  - Checked `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1632-1675`): does not populate `nested_p2m`; only translates L2 GVA -> L1 GFN.

- **Optional features/modes dependency:**
  - Nested virtualization (`XEN_DOMCTL_CDF_nested_virt` / `libxl` `nested_hvm`): Qubes default is **off** (`qubes-core-admin/templates/libvirt/xen.xml:25-27` disables `vmx`/`svm`; `tools/libs/light/libxl_create.c:468` sets `nested_hvm` default to `false`). Guest **cannot** change it (`d->options` is set only in `domain_create()` at `xen/common/domain.c:898`, and `HVM_PARAM_NESTEDHVM` returns `-EINVAL` at `xen/arch/x86/hvm/hvm.c:4166`).

- **Ratings:**
  - `defect: high` — Clear TOCTOU / use-after-free in page-table synchronization: an unprivileged nested-HVM guest can race `nestedhap_walk_L0_p2m()` against `XENMEM_decrease_reservation` to install a freed/reallocated host MFN into its writable nested EPT/NPT without any page reference.
  - `trigger under Qubes defaults: low` — Completely unreachable under Qubes OS defaults because nested virtualization is disabled for all qubes and cannot be enabled by a guest, stub domain, or driver domain.

---

## LEAD X44-0118-02 | xen/arch/x86/mm/hap/nested_hap.c:119 | nestedhap_walk_L0_p2m mishandles p2m_ioreq_server (bypasses write trapping) and read-only p2m_mmio_direct (infinite write-fault loop)

- **Path from attacker to line:**
  1. L2 guest running under an L1 HVM domain with nested virtualization enabled faults (read or write) on an L2 GPA mapped by L1 to an L1 GPA whose host p2m type is either:
     - `p2m_ioreq_server` (configured by a device model / stub domain via `XEN_DMOP_map_mem_type_to_ioreq_server` with `XEN_DMOP_IOREQ_MEM_ACCESS_WRITE` + `XEN_DMOP_set_mem_type(HVMMEM_ioreq_server)`), or
     - `p2m_mmio_direct` whose backing MFN is in `mmio_ro_ranges` (e.g., PCI passthrough MSI-X table/PBA page).
  2. `ept_handle_violation()` (`xen/arch/x86/hvm/vmx/vmx.c:3928`) or `svm_do_nested_pgfault()` (`xen/arch/x86/hvm/svm/svm.c:1593`) -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1841`) -> `nestedhvm_hap_nested_page_fault()` (`xen/arch/x86/mm/hap/nested_hap.c:180`) -> `nestedhap_walk_L0_p2m()` (`nested_hap.c:107`).
  3. On return (`NESTEDHVM_PAGEFAULT_DONE` or `NESTEDHVM_PAGEFAULT_DIRECT_MMIO`), `nestedhvm_hap_nested_page_fault()` calls `nestedhap_fix_p2m()` (`nested_hap.c:230`) -> `p2m_set_entry(nested_p2m, ..., p2mt_10, p2ma_10)` (`nested_hap.c:92`).

- **Attacker-controlled state and defect:**
  The L1 guest maps any of its L1 GFNs (including `p2m_ioreq_server` or read-only `p2m_mmio_direct` pages) into L2's EPT/NPT and accesses/writes it from L2.
  ```c
  /* xen/arch/x86/mm/hap/nested_hap.c:115-140 */
      mfn = get_gfn_type_access(p2m, L1_gpa >> PAGE_SHIFT, p2mt, p2ma,
                                0, page_order);

      rc = NESTEDHVM_PAGEFAULT_DIRECT_MMIO;
      if ( *p2mt == p2m_mmio_direct )
          goto direct_mmio_out;
      rc = NESTEDHVM_PAGEFAULT_MMIO;
      if ( *p2mt == p2m_mmio_dm )
          goto out;

      rc = NESTEDHVM_PAGEFAULT_L0_ERROR;
      if ( npfec.write_access && p2m_is_readonly(*p2mt) )
          goto out;

      if ( p2m_is_paging(*p2mt) || p2m_is_shared(*p2mt) || !p2m_is_ram(*p2mt) )
          goto out;

      if ( !mfn_valid(mfn) )
          goto out;

      rc = NESTEDHVM_PAGEFAULT_DONE;
  direct_mmio_out:
      *L0_gpa = mfn_to_maddr(mfn) + (L1_gpa & ~PAGE_MASK);
  out:
      p2m_put_gfn(p2m, gaddr_to_gfn(L1_gpa));
      return rc;
  ```
  Two distinct mishandled types occur in `nestedhap_walk_L0_p2m()`:
  1. **`p2m_ioreq_server` bypasses write-trapping and leaks `nested_p2m->ioreq.entry_count`:**
     - `shown`: `p2m_ioreq_server` is in `P2M_RAM_TYPES` (`xen/arch/x86/include/asm/p2m.h:88`) and NOT in `P2M_RO_TYPES` (`asm/p2m.h:107-110`). Therefore, even when `npfec.write_access` is set, `nestedhap_walk_L0_p2m()` does NOT return `NESTEDHVM_PAGEFAULT_L0_ERROR` (unlike `hvm_hap_nested_page_fault()` at `hvm.c:1997`, which explicitly routes `npfec.write_access && p2mt == p2m_ioreq_server` to `handle_mmio_with_translation()`). Instead it returns `NESTEDHVM_PAGEFAULT_DONE` with `p2mt_10 = p2m_ioreq_server`, and `nestedhap_fix_p2m()` installs a `p2m_ioreq_server` leaf entry into `nested_p2m`.
     - `shown`: `p2m_set_ioreq_server()` (`xen/arch/x86/mm/p2m.c:178,213`) sets `ioreq.flags = XEN_DMOP_IOREQ_MEM_ACCESS_WRITE` *only* on `p2m_get_hostp2m(d)`. Every `nested_p2m` is zero-allocated in `p2m_init_one()` (`p2m-basic.c:53`), so `nested_p2m->ioreq.flags` is permanently `0`. Both `ept_p2m_type_to_flags()` (`xen/arch/x86/mm/p2m-ept.c:98-100`: `entry->w = !(p2m->ioreq.flags & XEN_DMOP_IOREQ_MEM_ACCESS_WRITE);`) and `p2m_type_to_flags()` (`xen/arch/x86/mm/p2m-pt.c:74-78`) inspect `p2m->ioreq.flags` on the *passed* `p2m` (`nested_p2m`), see `0`, and install a **writable** EPT/NPT entry.
     - `shown`: `p2m_entry_modify()` (`xen/arch/x86/include/asm/p2m.h:1057-1063`) increments `nested_p2m->ioreq.entry_count++` when installing the 4K entry, which `p2m_flush_table_locked()` (`p2m.c:1384-1426`) never resets.
     - `inferred`: An L1 guest with nested virt enabled can map any `p2m_ioreq_server` write-trapped page (e.g., emulated VRAM / device-model-tracked RAM) into L2 and write directly to the backing RAM from L2 without generating any write traps or ioreq notifications to the device model/emulator.
  2. **`p2m_mmio_direct` in `mmio_ro_ranges` loops infinitely on L2 write fault:**
     - `shown`: Line 119 checks `if ( *p2mt == p2m_mmio_direct ) goto direct_mmio_out;` before checking `npfec.write_access` or `rangeset_contains_singleton(mmio_ro_ranges, mfn_x(mfn))` (compare L1 handling at `hvm.c:1999-2000`). On a write fault to a read-only direct MMIO page, `nestedhap_fix_p2m()` installs a read-only entry (`p2m-ept.c:107` `entry->w = 0`, `p2m-pt.c:89` omits `_PAGE_RW`) and `nestedhvm_hap_nested_page_fault()` returns `NESTEDHVM_PAGEFAULT_DONE` (`rc = 1` in `hvm.c:1843-1845`).
     - `inferred`: When L2 resumes and re-executes the write instruction, it immediately takes the exact same EPT violation / NPT `#NPF`, re-enters `nestedhvm_hap_nested_page_fault()`, reinstalls the same read-only entry, and returns `1` again, causing an infinite VM-exit loop (vCPU livelock) instead of emulating/discarding the write as L1 does. (Note: `entry->w = 0` prevents actual writes to the read-only MMIO page, so this sub-issue is a guest vCPU livelock/behavior defect rather than a write-protection bypass.)

- **Preconditions under Qubes defaults:**
  Requires an HVM domain with `XEN_DOMCTL_CDF_nested_virt` enabled (off by default in Qubes). Sub-issue 1 additionally requires a device model using `XEN_DMOP_map_mem_type_to_ioreq_server` / `HVMMEM_ioreq_server` (not used by Qubes's default QEMU stubdom, though a compromised stubdom has `XSM_DM_PRIV` to invoke it on its target). Sub-issue 2 additionally requires PCI passthrough with an `mmio_ro_ranges` page (e.g., MSI-X table) mapped `p2m_mmio_direct` into the nested-HVM domain.

- **Decisive lab observation:**
  1. For `p2m_ioreq_server`: in an HVM domain with `nestedhvm = 1`, map an ioreq server to `HVMMEM_ioreq_server` with `XEN_DMOP_IOREQ_MEM_ACCESS_WRITE`, mark L1 GFN `X` as `HVMMEM_ioreq_server`, map `X` in L2 EPT/NPT, and have L2 write to it. Observe that the write succeeds directly into backing RAM without trapping to the ioreq server, and the nested EPT/NPT leaf has write permission set.
  2. For `p2m_mmio_direct` + `mmio_ro_ranges`: map a read-only `p2m_mmio_direct` page into L2 and perform a write from L2; observe continuous EPT/NPT write-fault VM-exits with no forward progress instead of MMIO emulation.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `xen/arch/x86/mm/hap/nested_hap.c`, `p2m-ept.c:98-104`, and `p2m-pt.c:74-78` are identical to `r44`; not fixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `nested_hap.c`.
  - Tracker `/srv/qubes-lab/tracker`: no hits for `nestedhap_walk_L0_p2m` or `p2m_ioreq_server` with `nested_p2m`.

- **Comparison with r43:**
  `r43` (`xen/arch/x86/mm/hap/nested_hap.c:118-137`, `p2m-ept.c`, `p2m-pt.c`) has the identical code.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/mm/hap/nested_hap.c:nestedhap_walk_L0_p2m` and `xenidx.py query --tree r44 "p2m_ioreq_server write protection flags checked on non-host p2m table"`.
  - Checked `p2m_altp2m_get_or_propagate()` (`xen/arch/x86/mm/altp2m.c:248-314`) and `p2m_altp2m_propagate_change()` (`altp2m.c:575-644`): **same variant exists for `altp2m`** — `p2m_set_ioreq_server()` only sets `ioreq.flags` on `hostp2m` (`p2m.c:178`), while `altp2m` propagation passes `p2m_ioreq_server` into `p2m_set_entry(ap2m, ...)` where `ap2m->ioreq.flags == 0`, causing `ept_p2m_type_to_flags(ap2m)` to map `p2m_ioreq_server` writable in altp2m views too (outside this chunk, noted as variant).

- **Optional features/modes dependency:**
  - Nested virtualization (`XEN_DOMCTL_CDF_nested_virt`): Qubes default **off** (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot enable.
  - `HVMMEM_ioreq_server`: not configured by Qubes defaults (only via `XEN_DMOP_map_mem_type_to_ioreq_server` from dom0 or stubdom).
  - `mmio_ro_ranges`: present by default for PCI-passthrough driver domains (`sys-net`, `sys-usb`), which have nested virt off.

- **Ratings:**
  - `defect: medium` — Clear functional/isolation bug when `nested_hvm` is combined with `p2m_ioreq_server` (complete write-interception bypass) or read-only `p2m_mmio_direct` (vCPU livelock).
  - `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults because nested virtualization is disabled.

---

## LEAD X44-0118-03 | xen/arch/x86/mm/hap/nested_hap.c:203 | Stale ASSERT(p2ma_10 <= p2m_access_n2rwx) panics debug hypervisor on p2m_access_r_pw (10), and default branch logs overwritten p2ma_10

- **Path from attacker to line:**
  1. An introspection tool or stub domain (`XSM_DM_PRIV`) with an active `vm_event_monitor` ring calls `XENMEM_access_op` (`XENMEM_access_op_set_access`, `xen/common/mem_access.c:61-70`) with `access = XENMEM_access_r_pw` on an L1 HVM domain that has nested virtualization enabled (`XEN_DOMCTL_CDF_nested_virt`) on an Intel VMX host. `p2m_mem_access_sanity_check()` (`xen/arch/x86/mm/mem_access.c:468-471`) allows this (`is_hvm_domain(d) && cpu_has_vmx && hap_enabled(d)` — note `nestedhvm` is not excluded). `xenmem_access_to_p2m_access()` (`p2m.c:2237`) translates `XENMEM_access_r_pw` to `p2m_access_r_pw` (`= 10`, `xen/include/xen/mem_access.h:63`).
  2. L2 guest triggers an EPT violation on an L2 GPA mapped to that L1 GPA -> `ept_handle_violation()` (`vmx.c:3928`) -> `hvm_hap_nested_page_fault()` (`hvm.c:1841`) -> `nestedhvm_hap_nested_page_fault()` (`nested_hap.c:148`).
  3. `nestedhap_walk_L0_p2m()` (`nested_hap.c:180`) reads `p2ma_10 = p2m_access_r_pw` (`10`) from the host EPT and returns `NESTEDHVM_PAGEFAULT_DONE`.
  4. Control reaches `nested_hap.c:203`: `ASSERT(p2ma_10 <= p2m_access_n2rwx);` (`10 <= 9` is false).

- **Attacker-controlled state and defect:**
  An L2 guest triggers a nested EPT fault on a host page configured with `p2m_access_r_pw` (`10`).
  ```c
  /* xen/include/xen/mem_access.h:58-63 */
      p2m_access_rx2rw = 8,
      p2m_access_n2rwx = 9,
      p2m_access_r_pw = 10,
  ```
  ```c
  /* xen/arch/x86/mm/hap/nested_hap.c:203-224 */
      ASSERT(p2ma_10 <= p2m_access_n2rwx);
      /*NOTE: if assert fails, needs to handle new access type here */

      switch ( p2ma_10 )
      {
      case p2m_access_n ... p2m_access_rwx:
          break;
      case p2m_access_rx2rw:
          p2ma_10 = p2m_access_rx;
          break;
      case p2m_access_n2rwx:
          p2ma_10 = p2m_access_n;
          break;
      case p2m_access_r_pw:
          p2ma_10 = p2m_access_r;
          break;
      default:
          p2ma_10 = p2m_access_n;
          /* For safety, remove all permissions. */
          gdprintk(XENLOG_ERR, "Unhandled p2m access type:%d\n", p2ma_10);
          break;
      }
  ```
  Consequences:
  - `shown`: Commit `ff10aa9d8f` ("x86: Add Support for Paging-Write Feature", 2025-01-02) appended `p2m_access_r_pw = 10` after `p2m_access_n2rwx = 9` and added `case p2m_access_r_pw:` at `nested_hap.c:216-218`, but forgot to update `ASSERT(p2ma_10 <= p2m_access_n2rwx)` at line 203. In debug builds (`CONFIG_DEBUG=y`), `p2ma_10 == p2m_access_r_pw` (10) fails the `ASSERT` and panics the Xen hypervisor (host DoS). In release builds (including Qubes OS's `xen/.config` release build), `ASSERT()` compiles out and line 216 executes safely (`p2ma_10 = p2m_access_r`).
  - `shown`: At `nested_hap.c:220-222`, the `default:` case overwrites `p2ma_10 = p2m_access_n;` before printing `"Unhandled p2m access type:%d\n", p2ma_10`, so the error message always prints `0` instead of the unexpected enum value (minor diagnostic bug).

- **Preconditions under Qubes defaults:**
  Requires (1) a debug build of Xen (`CONFIG_DEBUG=y`; Qubes OS ships a release hypervisor, where `ASSERT` is compiled out), (2) an HVM domain on Intel VMX with `XEN_DOMCTL_CDF_nested_virt` enabled (off by default in Qubes), and (3) an active `vm_event_monitor` ring (dom0-enabled) with `XENMEM_access_r_pw` set on a page of that domain via `XENMEM_access_op_set_access`. None of these three hold under Qubes OS defaults.

- **Decisive lab observation:**
  On a debug Xen 4.22 build (`CONFIG_DEBUG=y`) on Intel VMX, enable `nestedhvm=1` and `vm_event` monitor on an HVM domain, set `XENMEM_access_r_pw` on an L1 GFN, and access that GFN from L2. Observe `Assertion 'p2ma_10 <= p2m_access_n2rwx' failed at arch/x86/mm/hap/nested_hap.c:203` followed by hypervisor panic.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `git show ff10aa9d8f -- xen/arch/x86/mm/hap/nested_hap.c` confirms `ff10aa9d8f` added `case p2m_access_r_pw:` without updating line 203; still unfixed in latest `dev-qubes` HEAD (identical to `r44`).
  - `xsa-history.tsv`: no XSAs listed for `nested_hap.c`.
  - Tracker `/srv/qubes-lab/tracker`: grep for `p2m_access_r_pw` returned no hits.

- **Comparison with r43:**
  `r43` (Xen 4.19.6) predates commit `ff10aa9d8f` (`p2m_access_r_pw` does not exist in `r43`), so the stale `ASSERT` at line 203 is **r44-only** (not present in `r43`). The minor overwritten-variable `gdprintk` at line 219 (`r43`) / 222 (`r44`) is present in both `r43` and `r44`.

- **Variants:**
  - Ran `grep -rn "p2m_access_n2rwx" xen/` and `xenidx.py query --tree r44 "switch on p2m_access_t with assertion on maximum access enum value"`.
  - Checked every other occurrence of `p2m_access_n2rwx` in `r44` (`p2m-ept.c:156`, `mem_access.c:164,189,251`, `hvm.c:1915`, `asm/p2m.h:996`, `arm/mmu/p2m.c:593`) and `xenmem_access_to_p2m_access()` (`p2m.c:2221-2257`) and `_p2m_get_mem_access()` (`mem_access.c:29-71`): all were properly updated for `p2m_access_r_pw` and none have a stale `<= p2m_access_n2rwx` assertion. Only `nested_hap.c:203` was missed.

- **Optional features/modes dependency:**
  - `CONFIG_DEBUG`: Qubes default **off** (release hypervisor build, `xen/.config`). Guest cannot change it.
  - Nested virtualization (`XEN_DOMCTL_CDF_nested_virt`): Qubes default **off** (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c:468`), guest cannot change it.
  - `vm_event` monitor ring (`XEN_DOMCTL_vm_event_op`): Qubes default **off** (dom0-only `XSM_PRIV`), guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional assertion failure (hypervisor panic in debug builds) introduced directly by commit `ff10aa9d8f` failing to update line 203 when adding `p2m_access_r_pw = 10` at line 216.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults (release build without `ASSERT`, nested virtualization off, and `vm_event` monitor off).
