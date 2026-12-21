# Findings — Chunk X43-0018 (`xen/arch/x86/hvm/hvm.c:1471-2871`, tree `r43`)

## LEAD X43-0018-01 | xen/arch/x86/hvm/hvm.c:2025 | Unvalidated `gla` and broken subpage R/O MMIO write handling in `hvm_hap_nested_page_fault()` (Qubes patch `0301`)

- **Path from attacker to line:**
  1. An HVM driver domain (e.g., `sys-usb` with an xHCI controller passed through when Xen's xHCI DbC console shares the controller via `dbgp=xhci,share=yes`) or a PVH hardware domain writes to a `p2m_mmio_direct` page marked in `mmio_ro_ranges` / `subpage_ro_ranges` (`xen/drivers/char/xhci-dbc.c:1230` -> `subpage_mmio_ro_add()` at `xen/arch/x86/mm.c:5058`).
  2. Hardware takes an EPT violation (Intel VMX: `ept_handle_violation()` at `xen/arch/x86/hvm/vmx/vmx.c:3772-3826`) or NPT fault (AMD SVM: `svm_do_nested_pgfault()` at `xen/arch/x86/hvm/svm/svm.c:1589-1617`).
  3. Both call `hvm_hap_nested_page_fault(gpa, gla, npfec)` (`xen/arch/x86/hvm/hvm.c:1784`). On AMD SVM, `svm.c:1617` always passes `gla = ~0UL` and `npfec.gla_valid = 0`. On Intel VMX, `vmx.c:3814-3824` sets `gla = ~0ULL` when `!q.gla_valid`, and sets `npfec.kind = npfec_kind_in_gpt` (where `gla` is the target VA being translated, not the VA of the faulting page-table frame) when `q.gla_valid && !q.gla_fault`.
  4. `hvm_hap_nested_page_fault()` reaches Qubes patch `0301` at `xen/arch/x86/hvm/hvm.c:2024-2030`, calling `subpage_mmio_write_accept(mfn, gla)` (`xen/arch/x86/mm.c:5210`) and `hvm_emulate_one_mmio(mfn_x(mfn), gla)` (`xen/arch/x86/hvm/emulate.c:2872`) -> `_hvm_emulate_one()` -> `mmio_ro_emulated_write()` (`xen/arch/x86/mm.c:5233`) -> `subpage_mmio_write_emulate()` (`xen/arch/x86/mm.c:5156`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:2024-2030 (added/modified by Qubes patch 0301) */
      if ( (p2mt == p2m_mmio_direct) && npfec.write_access && npfec.present &&
           (is_hardware_domain(currd) || subpage_mmio_write_accept(mfn, gla)) &&
           (hvm_emulate_one_mmio(mfn_x(mfn), gla) == X86EMUL_OKAY) )
      {
          rc = 1;
          goto out_put_gfn;
      }
  ```
  The guest controls the faulting GPA, memory access instruction, operand size, and guest page tables (and on Intel VMX, the guest linear address `gla`). `hvm.c:2024-2026` fails to verify `npfec.gla_valid && npfec.kind == npfec_kind_with_gla`, uses `gla` instead of `gpa` for the subpage check, only treats `X86EMUL_OKAY` as handled, and dispatches into Qubes patch `0301`'s incomplete `mmio_ro_emulated_write()` / `subpage_mmio_write_emulate()` in `xen/arch/x86/mm.c:5179-5255`:
  1. `[shown]` **Wrong subpage offset check and guaranteed `domain_crash()` on AMD SVM:** `svm_do_nested_pgfault()` (`svm.c:1617`) passes `gla = ~0UL`. `subpage_mmio_write_accept(mfn, ~0UL)` (`mm.c:5212,5219`) checks `PAGE_OFFSET(~0UL) == 0xfff` (bit 511) instead of `PAGE_OFFSET(gpa)`. Then `hvm_emulate_one_mmio(mfn_x(mfn), ~0UL)` sets `mmio_ro_ctxt.cr2 = ~0UL` (`emulate.c:2886`), so `mmio_ro_emulated_write()` (`mm.c:5244`) rejects every real write (`offset != mmio_ro_ctxt->cr2`), returning `X86EMUL_UNHANDLEABLE`. `hvm_hap_nested_page_fault()` returns `rc = 0` and `svm_do_nested_pgfault()` crashes the domain (`domain_crash`). The same failure occurs on Intel VMX whenever `!npfec.gla_valid`.
  2. `[shown]` **Missing `npfec_kind_with_gla` guard on Intel VMX:** When `q.gla_valid == 1 && q.gla_fault == 0` (`npfec.kind == npfec_kind_in_gpt`, e.g., hardware page-table walk A/D bit update on a guest page table placed in the `p2m_mmio_direct` frame), `gla` is the target VA of the instruction, not a linear address mapping `mfn`. `subpage_mmio_write_accept(mfn, gla)` tests `PAGE_OFFSET(gla)` and `hvm_emulate_one_mmio(mfn_x(mfn), gla)` matches `offset == mmio_ro_ctxt->cr2` (`gla == gla`), redirecting an instruction's write to `gla` onto `mfn`.
  3. `[shown]` **`X86EMUL_EXCEPTION` crashes the domain instead of delivering the exception:** `hvm_emulate_one_mmio()` (`emulate.c:2911-2915`) injects the guest exception via `hvm_inject_event()` and writes back register state, then returns `X86EMUL_EXCEPTION`. Because `hvm.c:2026` tests `== X86EMUL_OKAY`, it falls through to `rc = fall_through` (`0`) and crashes the domain (`vmx.c:3856`).
  4. `[shown]` **Coupled patch-`0301` callee bypasses subpage R/O protection by writing to page offset 0 (`xen/arch/x86/mm.c:5179-5206`, `5243`):** For any allowed 1/2/4/8-byte write dispatched from `hvm.c:2025-2026` on Intel VMX, `subpage_mmio_write_emulate()` maps the page at `addr = subpage_mmio_map_page(entry)` (`mm.c:5179`) and calls `writeb/writew/writel/writeq(..., addr)` (`mm.c:5191-5200`) **without adding `+ offset`**. Every write to a writable subpage offset actually writes to byte offset `0` of `mfn`, overwriting read-only MMIO registers at offset `0` (e.g., whenever `subpage_mmio_ro_add()` covers offset `0` or spans a page boundary via `mm.c:5107`). In addition, `mmio_ro_emulated_write()` (`mm.c:5243`) omits a `bytes <= MMIO_RO_SUBPAGE_GRAN` (8) check, so a naturally aligned 16/32/64-byte SSE/AVX store to a writable 8-byte slot reaches `default: ASSERT_UNREACHABLE()` at `mm.c:5204` (host panic on debug builds; silent ignore on release builds).
  5. `[inferred]` If an xHCI controller's DbC registers protected by `subpage_mmio_ro_add()` (`xhci-dbc.c:1230`) start at or cross onto offset `0` of a 4 KiB page while `dbgp=xhci,share=yes` is active and the controller is passed through to `sys-usb`, `sys-usb` writing to a writable register in that page corrupts the Xen-owned DbC register at offset `0` instead of the intended register.

- **Preconditions under Qubes defaults:**
  - Requires `subpage_mmio_ro_add()` to have registered at least one MMIO page. In `r43`, the sole caller is `dbc_uart_init_postirq()` (`xen/drivers/char/xhci-dbc.c:1230`), active only when Xen is booted with xHCI Debug Capability console (`dbgp=xhci` / `console=dbgp`).
  - For a non-dom0 driver domain (`sys-usb`) to map and fault on that MMIO page, Xen must additionally be booted with `dbgp=xhci,share=yes` (`XHCI_SHARE_ANY`, `xhci-dbc.c:1225`, which does not hide the xHCI device from domU passthrough; default `share` is `XHCI_SHARE_HWDOM`, which hides the device from passthrough).
  - Could not establish from source alone which specific hardware xHCI controllers place `dbc_reg` at or across a 4 KiB page boundary (depends on each controller's `xhc_dbc_offset`).

- **Decisive observation for a lab test:**
  - On a Qubes 4.3 (`r43`, `xen-4.19.6-9`) host booted with `dbgp=xhci,share=yes` and the xHCI controller passed through to an HVM driver domain:
    - On AMD SVM: any valid write from the driver domain to a writable offset on the DbC MMIO page triggers an unhandled NPT fault and `domain_crash()` on the driver domain.
    - On Intel VMX: a naturally aligned 4-byte write from the driver domain to a writable non-zero offset `O` of the DbC MMIO page leaves offset `O` unchanged and instead modifies byte offset `0` of that physical MMIO page; a naturally aligned 16-byte SSE store to offset `O` logs a warning / hits `ASSERT_UNREACHABLE()` on debug builds.

- **Duplicate search:**
  - **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable):** All three bugs were fixed upstream in April 2025, after Qubes backported `8847d6e23f` as `0301`:
    - `8f36bde2b2` (`x86/hvm: fix handling of accesses to partial r/o MMIO pages`, 2025-04-09) — removed `subpage_mmio_write_accept()` and `hvm_emulate_one_mmio()` from `hvm_hap_nested_page_fault()` and routed `p2m_mmio_direct` R/O pages through `handle_mmio_with_translation()` and an HVM MMIO ops handler (`xen/arch/x86/hvm/mmio.c`).
    - `38d0780979` (`x86/mm: account for the offset when performing subpage r/o MMIO access`, 2025-04-09) — fixed `addr + offset` in `subpage_mmio_write_emulate()`.
    - `8dbd9966f8` (`x86: constrain sub-page access length in mmio_ro_emulated_write()`, 2025-04-28) — constrained `bytes <= MMIO_RO_SUBPAGE_GRAN`.
    - None of these three fixes are backported to Qubes R4.3 `qubes-vmm-xen` (`r43`, 4.19.6-9).
  - **`xsa-history.tsv`:** No XSA covers `subpage_mmio_*` or patch `0301`.
  - **Public tracker (`ssh aws` `/srv/qubes-lab/tracker`):** `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:32,154` (item **C-01**) previously documented the missing `+ offset` in `mm.c` (`38d0780979`), but did **not** document the `hvm_hap_nested_page_fault()` `gla`/`~0UL`/`npfec_kind_in_gpt`/`X86EMUL_EXCEPTION` defects (`8f36bde2b2`) or the missing `bytes <= 8` bound (`8dbd9966f8`) in Qubes R4.3.

- **Comparison with `r44` (`/srv/lanes/xenwave/trees/r44`):**
  - **Fixed in `r44` (Xen 4.22.0):** `r44/xen/arch/x86/hvm/hvm.c:1995-2006` routes `(p2mt == p2m_mmio_direct && rangeset_contains_singleton(mmio_ro_ranges, mfn_x(mfn)))` through `handle_mmio_with_translation(gla, gfn, npfec)`, and `r44/xen/arch/x86/mm.c:5201` calls `write_mmio(addr + offset, data, len)`. Only `r43` (Qubes OS 4.3) is affected.

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_hap_nested_page_fault`: checked `nestedhvm_hap_nested_page_fault` (`nested_hap.c:148-231`, does not call `subpage_mmio_write_accept` or `hvm_emulate_one_mmio`), `svm_do_nested_pgfault` (`svm.c:1589-1660`, passes `gla = ~0UL` directly into this bug), `p2m_mem_access_check` (`mem_access.c:130-250`, checks `npfec.gla_valid`).
  - `xenidx.py query --tree r43 "nested page fault passes guest linear address to read-only MMIO write emulation without checking gla valid"`: checked `pv_ro_page_fault` / `mmio_ro_do_page_fault` (`xen/arch/x86/pv/ro-page-fault.c:316-407` — restricted to `is_hardware_domain(currd)` PV dom0 and uses valid CR2 `addr`, though it shares the `mm.c` `subpage_mmio_write_emulate()` missing `+ offset` and `bytes > 8` bugs when `dbgp=xhci` is enabled), and `known_gla` (`xen/arch/x86/hvm/emulate.c:1228-1247`, safely populated only when `npfec.gla_valid` is set by `handle_mmio_with_translation`).

- **Optional features / Qubes defaults:**
  - `dbgp=xhci` / `console=dbgp`: **off by default** (Xen boot command line; only enabled manually for USB3 DbC serial debugging; `qubes-vmm-xen` ships `0301`–`0306` enabling the option, not turning it on in default GRUB config). Guest cannot enable it.
  - `dbgp=xhci,share=yes` (`XHCI_SHARE_ANY`): **off by default** (`xen/drivers/char/xhci-dbc.c:237` defaults `share` to `XHCI_SHARE_HWDOM`, which hides the controller from non-dom0 passthrough). Guest cannot change it.

- **Ratings:**
  - `defect: high` — Three distinct upstream-confirmed bugs in Qubes R4.3 patch `0301` (`8f36bde2b2`, `38d0780979`, `8dbd9966f8`) break AMD SVM subpage MMIO handling completely, fail to check `npfec.gla_valid`/`npfec_kind_with_gla` and `X86EMUL_EXCEPTION`, and write allowed subpage MMIO stores to page offset `0` (bypassing subpage R/O protection on offset `0`).
  - `trigger under Qubes defaults: low` — Requires booting Xen with non-default `dbgp=xhci,share=yes` (and passing that xHCI controller to `sys-usb`), which is disabled under default Qubes OS 4.3 boot parameters.

---

## LEAD X43-0018-02 | xen/arch/x86/hvm/hvm.c:1752 | Unvalidated `XEN_DMOP_inject_event` fields reach `hvm_inject_event()` with `ASSERT()`-only checks and release-build VMX `BUG_ON()`

- **Path from attacker to line:**
  1. A compromised PV64 Linux stub domain (standard Qubes device model for HVM qubes such as `sys-net`/`sys-usb`) invokes `__HYPERVISOR_dm_op` (`xen/arch/x86/hvm/dm.c:324`) targeting its HVM domain `d`. `xsm_dm_op(XSM_DM_PRIV, d)` (`xen/include/xsm/dummy.h:717`) permits the stub domain.
  2. `case XEN_DMOP_inject_event:` (`xen/arch/x86/hvm/dm.c:522-533`) checks only `data->pad0 || data->pad1` and calls `inject_event(d, data)` (`dm.c:301-322`), which checks only `data->vcpuid < d->max_vcpus` and busy state, then copies `type`, `insn_len`, `error_code`, `cr2`, and `vector` verbatim into `v->arch.hvm.inject_event` with zero validation.
  3. On the next VM resume of the target HVM vCPU, `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:529-537`) checks `v->arch.hvm.inject_event.vector >= 0` and `!hvm_event_pending(v)`, and calls `hvm_inject_event(&v->arch.hvm.inject_event)` (`hvm.c:534`).
  4. `hvm_inject_event()` (`hvm.c:1744-1782`) executes `ASSERT()`-only checks at `hvm.c:1751-1755` and forwards `event` to `vmx_inject_event()` (`xen/arch/x86/hvm/vmx/vmx.c:2041-2120`) or `svm_inject_event()` (`xen/arch/x86/hvm/svm/svm.c:1270-1398`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:1744-1756 */
  void hvm_inject_event(const struct x86_event *event)
  {
      struct vcpu *curr = current;
      const uint8_t vector = event->vector;
      const bool has_ec = ((event->type == X86_EVENTTYPE_HW_EXCEPTION) &&
                           (vector < 32) && ((X86_EXC_HAVE_EC & (1u << vector))));

      ASSERT(vector == event->vector); /* Confirm no truncation. */
      if ( has_ec )
          ASSERT(event->error_code != X86_EVENT_NO_EC);
      else
          ASSERT(event->error_code == X86_EVENT_NO_EC);
  ```
  The stub domain controls arbitrary `uint8_t type`, `uint8_t vector`, `uint8_t insn_len`, `uint32_t error_code`, and `uint64_t cr2`.
  1. `[shown]` **Release-build host panic via VMX `BUG_ON()` on Intel CPUs supporting 0-length event injection (`IA32_VMX_MISC` bit 30):** Passing `type = XEN_DMOP_EVENT_sw_int` (`4`), `vector = N`, `insn_len = 0`, `error_code = ~0U` writes `VM_ENTRY_INSTRUCTION_LEN = 0` (`vmx.c:2098-2099`) and injects software interrupt `N`. When the target HVM vCPU is in 32-bit protected mode with a task gate at IDT vector `N`, VM entry succeeds on CPUs with `IA32_VMX_MISC` bit 30 and immediately exits with `EXIT_REASON_TASK_SWITCH` (`source == 3`, `IntrType == 4 > 3`) and `VM_EXIT_INSTRUCTION_LEN == 0`. `vmx_vmexit_handler()` (`vmx.c:4454-4457`) calls `get_instruction_length()` (`vmx.c:3082-3089`), which hits `BUG_ON((len < 1) || (len > MAX_INST_LEN))` (`vmx.c:3087`) — crashing the entire Xen host even on Qubes release builds (`# CONFIG_DEBUG is not set`).
  2. `[shown]` **Debug-build host panic via `ASSERT()`:** On `CONFIG_DEBUG=y` builds, any inconsistent `(type, vector, error_code)` tuple (e.g., `type = 3`, `vector = 14`, `error_code = ~0U`; or `type = 0`, `vector = 14`, `error_code = ~0U`; or `error_code = 0x10000`) panics Xen at `hvm.c:1753,1755`, `vmx.c:1980,2078`, or `svm.c:1309,1389`.
  3. `[shown]` **Unvalidated VMCS/VMCB event injection on release builds:** In Qubes release builds (`# CONFIG_DEBUG is not set`), the `ASSERT()` checks in `hvm_inject_event()` compile out; invalid event combinations pass into `VM_ENTRY_INTR_INFO` / `vmcb->event_inj`, causing VM-entry failure (`vmx_vmentry_failure()` / `VMEXIT_INVALID`), un-ratelimited VMCS/VMCB console dumps, and `domain_crash()` on the target HVM domain.

- **Preconditions under Qubes defaults:**
  - Attacker is a compromised PV64 Linux stub domain running for any HVM qube (default in Qubes OS: `qubes-core-admin/templates/libvirt/xen.xml:196-197`, `linux-stubdom` defaults `True`).
  - Default `# CONFIG_XSM is not set` (`r43/xen/.config`) grants stub domains `XSM_DM_PRIV` for `dm_op` on their target HVM domain (`xen/include/xsm/dummy.h:717-721`).
  - For the release-build host panic (`vmx.c:3087`), the host must be an Intel CPU advertising `IA32_VMX_MISC` bit 30 (software event injection with instruction length 0, standard on modern Intel CPUs) and the target HVM vCPU must execute in 32-bit protected mode with a task gate at the injected IDT vector (note: the stubdom already has full write access to the target HVM domain's RAM via foreign mappings and controls its emulated devices, or cooperates with the HVM guest). For the `ASSERT()` panic, `CONFIG_DEBUG=y` is required (Qubes ships `# CONFIG_DEBUG is not set`).

- **Decisive observation for a lab test:**
  - On an Intel host with `IA32_VMX_MISC` bit 30 running a release build of Xen (`# CONFIG_DEBUG is not set`), a stub domain issuing `XEN_DMOP_inject_event` with `type = XEN_DMOP_EVENT_sw_int` (`4`), `vector = N` (pointing to a 32-bit IDT task gate in the target HVM guest), `insn_len = 0`, `error_code = ~0U` causes Xen to stop with `Xen BUG at vmx.c:3087`. On a `CONFIG_DEBUG=y` build (Intel or AMD), passing `(type = 3, vector = 14, error_code = ~0U)` stops Xen at `Assertion 'event->error_code != X86_EVENT_NO_EC' failed` in `hvm_inject_event()`.

- **Duplicate search:**
  - **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes`):** Still unpatched (`dm.c:inject_event` unchanged since `e1060c760d`, `hvm_inject_event` unchanged since `1eeb7c3379` constant rename).
  - **`xsa-history.tsv`:** No XSA covers `XEN_DMOP_inject_event` or `hvm_inject_event` validation.
  - **Public tracker (`ssh aws` `/srv/qubes-lab/tracker`):** **Duplicate** of existing tracker findings **`EXP-U19-05`** (`ops/memory/notes/facts/2026-12.md:228`), **`X44-0035-01`** (`work/XF44-0035/FINDINGS.md:3`), and **`X44-0060-01`** (verified in `work/XV-004/SUMMARY.md:17` and `work/XV-004/VERIFY.md:151-154`).

- **Comparison with `r44` (`/srv/lanes/xenwave/trees/r44`):**
  - **Identical defect in `r44`:** `r44/xen/arch/x86/hvm/dm.c:302-323` and `r44/xen/arch/x86/hvm/hvm.c:1767-1805` have the exact same missing validation and `ASSERT()`-only checks (with renamed constant `X86_ET_HW_EXC`).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_inject_event`: checked `dm.c:inject_event` (`301-322`), `vmx_inject_event` (`vmx.c:2041-2120`), and `svm_inject_event` (`svm.c:1270-1398`), all part of this same unvalidated chain; checked `pv_inject_event` (`xen/arch/x86/pv/traps.c:21-95`), which has matching `ASSERT()` checks but is only called by internal Xen paths (no `dm_op` entry).
  - `xenidx.py query --tree r43 "device model injects event with unvalidated type vector error code or instruction length checked only by ASSERT"`: checked `vmx_propagate_intr` (`vmx.c:3950-3975`), which reads hardware VMCS `VM_EXIT_INTR_INFO` / `VM_EXIT_INSTRUCTION_LEN` rather than untrusted hypercall inputs.

- **Optional features / Qubes defaults:**
  - PV64 Linux stub domain for HVM qubes: **on by default** in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `linux-stubdom` defaults to `True`; every HVM qube such as `sys-net` and `sys-usb` runs with a PV64 stub domain). Guest cannot change this.
  - `IA32_VMX_MISC` bit 30 (0-length software event injection): hardware feature present by default on modern Intel CPUs (Haswell+/Broadwell+); not guest-configurable.
  - `CONFIG_DEBUG`: **off by default** (`r43/xen/.config:140`: `# CONFIG_DEBUG is not set`).

- **Ratings:**
  - `defect: high` — Unvalidated stub-domain hypercall inputs violate `hvm_inject_event()` / `vmx_inject_event()` invariants, causing a release-build host `BUG_ON()` panic on Intel CPUs supporting 0-length software event injection (plus immediate `ASSERT()` host panics on debug builds).
  - `trigger under Qubes defaults: high` — Every default Qubes HVM qube (`sys-net`, `sys-usb`) has a PV64 stub domain with `XSM_DM_PRIV` access to `XEN_DMOP_inject_event` and full memory access to its HVM target domain on Intel hosts.

---

## LEAD X43-0018-03 | xen/arch/x86/hvm/hvm.c:2772 | `_hvm_map_guest_frame()` leaks `write_map` entry with dangling `struct page_info *` when `__map_domain_page_global()` fails

- **Path from attacker to line:**
  1. An HVM guest with nested virtualisation enabled (`XEN_DOMCTL_CDF_nested_virt`) executes nested VMX `VMPTRLD` (`nvmx_handle_vmptrld()` -> `xen/arch/x86/hvm/vmx/vvmx.c:1794`) or nested SVM `VMRUN` (`nestedsvm_vmcb_map()` -> `xen/arch/x86/hvm/svm/nestedsvm.c:54`).
  2. Those call `hvm_map_guest_frame_rw(gfn, 1, &writable)` (`xen/arch/x86/hvm/hvm.c:2778-2783`) -> `_hvm_map_guest_frame(gfn, true, writable)` (`hvm.c:2733-2776`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:2756-2775 */
      if ( writable && *writable )
      {
          struct hvm_write_map *track = xmalloc(struct hvm_write_map);

          if ( !track )
          {
              put_page(page);
              return NULL;
          }
          track->page = page;
          spin_lock(&d->arch.hvm.write_map.lock);
          list_add_tail(&track->list, &d->arch.hvm.write_map.list);
          spin_unlock(&d->arch.hvm.write_map.lock);
      }

      map = __map_domain_page_global(page);
      if ( !map )
          put_page(page);

      return map;
  ```
  1. `[shown]` **Leaked `struct hvm_write_map` and dangling `track->page` pointer on error:** `track` is allocated and appended to `d->arch.hvm.write_map.list` *before* `__map_domain_page_global(page)` is called. When `__map_domain_page_global(page)` returns `NULL`, line `2773` releases the page reference with `put_page(page)` and returns `NULL` to the caller without removing or freeing `track`. Because the caller receives `NULL`, it never calls `hvm_unmap_guest_frame()`, and `hvm_domain_destroy()` never drains `d->arch.hvm.write_map.list`.
  2. `[shown]` **Stale list entry corruption / permanent Xen heap leak:** Each failed call permanently leaks a `struct hvm_write_map` on `d->arch.hvm.write_map.list` with a `page` pointer whose reference was already dropped. If the same `page` is later mapped and unmapped via `hvm_unmap_guest_frame()` (`hvm.c:2810-2817`), the first matching `track` (the stale one) is removed while the live mapping's `track` remains stranded; if `hvm_mapped_guest_frames_mark_dirty()` (`hvm.c:2829-2830`) runs during live migration, it traverses the stale `track->page`.

- **Preconditions under Qubes defaults:**
  - Requires `permanent == true`, which in `r43` is passed exclusively by nested VMX (`vvmx.c:1794`) and nested SVM (`nestedsvm.c:54`). Nested virtualisation is **disabled by default** in Qubes OS (`libxl_create.c:529`, `nested_hvm` defaults `false`).
  - Also requires `__map_domain_page_global(page)` (`xen/arch/x86/domain_page.c:297-310`) to return `NULL`. On release (`NDEBUG`) builds, `map_domain_page_global()` returns the directmap address `mfn_to_virt(mfn)` without calling `vmap()` whenever `mfn <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` (~5 TiB), so `vmap()` exhaustion only applies on hosts with physical RAM above the directmap limit or on debug builds.

- **Decisive observation for a lab test:**
  - On a nested-virtualisation-enabled HVM guest where `__map_domain_page_global()` fails (e.g., via vmap exhaustion in a debug build or fault injection), `hvm_map_guest_frame_rw(gfn, 1, &writable)` returns `NULL` while `d->arch.hvm.write_map.list` grows by one entry pointing at the released `page`, and that `struct hvm_write_map` remains unfreed after domain destruction.

- **Duplicate search:**
  - **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes`):** Still unpatched (`git log -L :_hvm_map_guest_frame:xen/arch/x86/hvm/hvm.c`, last touched by `de577618c2`).
  - **`xsa-history.tsv`:** No XSA covers `_hvm_map_guest_frame()`.
  - **Public tracker (`ssh aws` `/srv/qubes-lab/tracker`):** Previously noted as an observation in `work/XF44-0036/SUMMARY.md:26` and `work/XV-004/SPOTCHECK.tsv:27` (not opened as a separate lead in `XF44-0036`).

- **Comparison with `r44` (`/srv/lanes/xenwave/trees/r44`):**
  - **Identical code in `r44`:** `r44/xen/arch/x86/hvm/hvm.c:2706-2749` has the exact same ordering (`list_add_tail` before `__map_domain_page_global`, missing cleanup on `!map`).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:_hvm_map_guest_frame`: checked `event_fifo.c:map_guest_page` (`423-444`), `viridian.c:viridian_map_guest_page` (`1047-1078`), and `domain.c:map_guest_area` (`1545-1656`); all three call `__map_domain_page_global()` *before* publishing state and clean up references properly on `NULL`.
  - `xenidx.py query --tree r43 "insert tracking entry into list before mapping page and leak entry on map failure"`: checked `grant_table.c:get_maptrack_handle` (`634-711`) and `memory.c:xenmem_add_to_physmap` (`851-950`); no matching error-path list leak found.

- **Optional features / Qubes defaults:**
  - Nested virtualisation (`nested_hvm` / `XEN_DOMCTL_CDF_nested_virt`): **off by default** (`r43/tools/libs/light/libxl_create.c:529`: `libxl_defbool_setdefault(&b_info->nested_hvm, false)`, and `qubes-core-admin/templates/libvirt/xen.xml` never enables it). Guest cannot enable it.
  - Debug build (`!NDEBUG`) or RAM above x86-64 directmap ceiling: **off by default** (`r43/xen/.config:140` `# CONFIG_DEBUG is not set`).

- **Ratings:**
  - `defect: medium` — Clear error-path memory leak and dangling `page` tracking pointer on `d->arch.hvm.write_map.list` that could be trivially avoided by calling `__map_domain_page_global()` before inserting `track`.
  - `trigger under Qubes defaults: low` — Requires nested virtualisation (off by default in Qubes) and `__map_domain_page_global()` returning `NULL` (avoided by directmap fast path in `NDEBUG` builds for typical host RAM sizes).

---

## LEAD X43-0018-04 | xen/arch/x86/hvm/hvm.c:2805 | `hvm_unmap_guest_frame()` uses `page_get_owner(page)` for `write_map` locking, causing `arch.pv`/`arch.hvm` union type confusion on foreign or shared pages

- **Path from attacker to line:**
  1. An HVM domain `d_cur` with nested virtualisation enabled (`XEN_DOMCTL_CDF_nested_virt`) maps a foreign page (`p2m_map_foreign`, e.g., owned by a PV domain `fdom`) or a shared page (`p2m_ram_shared`, owned by `dom_cow` when `CONFIG_MEM_SHARING=y`) into its P2M at `gfn`.
  2. `d_cur` points a nested VMX structure (`VMPTRLD` -> `vvmx.c:1794`, or MSR/IO bitmap -> `vvmx.c:798,823`) or nested SVM VMCB (`VMRUN` -> `nestedsvm.c:54`) at `gfn`.
  3. `_hvm_map_guest_frame(gfn, true, writable)` (`xen/arch/x86/hvm/hvm.c:2733-2776`) calls `check_get_page_from_gfn(d_cur, _gfn(gfn), !writable, &p2mt, &page)` (`xen/common/memory.c:1921`) -> `get_page_from_gfn()` -> `get_page_from_mfn_and_type()` (`xen/arch/x86/mm/p2m.c:331-363`). At `p2m.c:349-360` (`p2m_is_foreign(t)`), `get_page_from_mfn_and_type()` succeeds and returns `page` owned by the foreign domain `fdom != d_cur` (or `dom_cow` at `p2m.c:343-347` for `p2m_is_shared(t)`). For writable mappings, `_hvm_map_guest_frame()` inserts `track` into **`d_cur->arch.hvm.write_map.list`** (`hvm.c:2739,2766-2768`).
  4. When the nested mapping is later released (e.g., another `VMPTRLD`/`VMRUN`, `VMCLEAR`, bitmap change, or vCPU teardown), the caller invokes `hvm_unmap_guest_frame(p, 1)` (`vvmx.c:777,809,841,1807,1819`; `nestedsvm.c:46,61,130`; `nestedhvm.c:36`), reaching `xen/arch/x86/hvm/hvm.c:2805-2818`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:2790-2822 */
  void hvm_unmap_guest_frame(void *p, bool permanent)
  {
      mfn_t mfn;
      struct page_info *page;

      if ( !p )
          return;

      mfn = domain_page_map_to_mfn(p);
      page = mfn_to_page(mfn);

      if ( !permanent )
          unmap_domain_page(p);
      else
      {
          struct domain *d = page_get_owner(page);
          struct hvm_write_map *track;

          unmap_domain_page_global(p);
          spin_lock(&d->arch.hvm.write_map.lock);
          list_for_each_entry(track, &d->arch.hvm.write_map.list, list)
              if ( track->page == page )
              {
                  paging_mark_dirty(d, mfn);
                  list_del(&track->list);
                  xfree(track);
                  break;
              }
          spin_unlock(&d->arch.hvm.write_map.lock);
      }

      put_page(page);
  }
  ```
  In `struct arch_domain` (`xen/arch/x86/include/asm/domain.h:327-330`), `pv` and `hvm` share a union:
  ```c
      union {
          struct pv_domain pv;
          struct hvm_domain hvm;
      };
  ```
  Because `hvm_unmap_guest_frame()` does not receive the mapping domain `d_cur` and instead reads `struct domain *d = page_get_owner(page)` (even for read-only permanent mappings from `hvm_map_guest_frame_ro()`, which never added a `write_map` entry!):
  1. `[shown]` **Union type confusion (`arch.pv` vs `arch.hvm`), memory corruption, and host crash:** When `page` belongs to a foreign **PV** domain (`fdom`, via `p2m_map_foreign`) or `dom_cow` (via `p2m_ram_shared`, non-HVM system domain), `d` is NOT an HVM domain. `spin_lock(&d->arch.hvm.write_map.lock)` and `spin_unlock(...)` mutate bytes inside `d->arch.pv` (or uninitialized memory in `dom_cow->arch`), and `list_for_each_entry(track, &d->arch.hvm.write_map.list, list)` dereferences non-list fields of `d->arch.pv` (typically `NULL` or unrelated pointers) as `struct list_head`, causing an immediate hypervisor page fault (host panic), deadlock, or corruption of the foreign PV domain's `arch.pv` state.
  2. `[shown]` **Wrong-domain list search, dangling `write_map` leak, and missed dirty marking when `fdom` is HVM:** When `page` belongs to another HVM domain `fdom != d_cur`, `_hvm_map_guest_frame()` added `track` to `d_cur->arch.hvm.write_map.list`, whereas `hvm_unmap_guest_frame()` searches `fdom->arch.hvm.write_map.list`. The entry in `d_cur->arch.hvm.write_map.list` is never removed or freed (leaking `track` with a dangling `page` pointer after `put_page(page)` at line `2821`), and if `fdom` happened to have its own `write_map` entry for the same `page`, `hvm_unmap_guest_frame()` removes and frees `fdom`'s tracking entry instead.

- **Preconditions under Qubes defaults:**
  - Requires nested virtualisation (`XEN_DOMCTL_CDF_nested_virt`, **off by default** in Qubes OS) on `d_cur`.
  - Also requires `d_cur` to have either a `p2m_map_foreign` page owned by another domain (only domains with `XSM_TARGET` / `XSM_DM_PRIV` or foreign-mapping privilege, e.g., an HVM stub domain or HVM toolstack domain, can create `p2m_map_foreign` mappings via `XENMEM_add_to_physmap_range(XENMAPSPACE_gmfn_foreign)`; Qubes defaults to PV64 stub domains, not HVM stub domains) OR a `p2m_ram_shared` page (`CONFIG_MEM_SHARING` is not set in `r43/xen/.config`).

- **Decisive observation for a lab test:**
  - On a Xen host where an HVM domain with `nested_hvm=1` holds a `p2m_map_foreign` page owned by a PV domain (or a `p2m_ram_shared` page under `CONFIG_MEM_SHARING=y`) and maps/unmaps that GFN as its nested VMCS/VMCB or MSR/IO bitmap, `hvm_unmap_guest_frame(p, 1)` resolves `page_get_owner(page)` to the non-HVM domain and immediately faults or deadlocks in `spin_lock(&d->arch.hvm.write_map.lock)` / `list_for_each_entry()` on `d->arch.hvm.write_map.list` (aliasing `d->arch.pv`), crashing Xen.

- **Duplicate search:**
  - **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes`):** Still unpatched (`git log -L :hvm_unmap_guest_frame:xen/arch/x86/hvm/hvm.c`, last touched by `de577618c2`).
  - **`xsa-history.tsv`:** No XSA covers `hvm_unmap_guest_frame()`.
  - **Public tracker (`ssh aws` `/srv/qubes-lab/tracker`):** **New finding** — not present anywhere in `/srv/qubes-lab/tracker` (note: `work/XF44-0036/LEDGER.tsv:24` marked `hvm_unmap_guest_frame` `clean` and did not identify this bug).

- **Comparison with `r44` (`/srv/lanes/xenwave/trees/r44`):**
  - **Identical defect in `r44`:** `r44/xen/arch/x86/hvm/hvm.c:2763-2795` has the exact same `struct domain *d = page_get_owner(page);` and `d->arch.hvm.write_map` access without checking `is_hvm_domain(d)` or passing the mapping domain.

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_unmap_guest_frame`: checked `event_fifo.c:unmap_guest_page` (`446-458`), `viridian.c:viridian_unmap_guest_page` (`1080-1093`), and `domain.c:unmap_guest_area` (`1663-1687`). None of them derive a domain via `page_get_owner(page)` or access a unioned `arch.hvm` field (`unmap_guest_area` uses `v->domain` directly; `event_fifo`/`viridian` only call `unmap_domain_page_global` and `put_page_and_type`).
  - `xenidx.py query --tree r43 "unmap guest frame uses page_get_owner instead of mapping domain accessing hvm union field"`: checked `xen/common/xenoprof.c:unshare_xenoprof_page_with_guest` (`209-221`) and `domain_page.c:unmap_domain_page` (`168-224`); no other site accesses `d->arch.hvm` through `page_get_owner(page)`.

- **Optional features / Qubes defaults:**
  - Nested virtualisation (`nested_hvm` / `XEN_DOMCTL_CDF_nested_virt`): **off by default** (`r43/tools/libs/light/libxl_create.c:529`, `nested_hvm` defaults `false`; `qubes-core-admin/templates/libvirt/xen.xml` never enables it). Guest cannot enable it.
  - Foreign P2M mappings (`p2m_map_foreign`) in an HVM domain: requires an HVM domain with foreign-mapping privilege (Qubes defaults to PV64 Linux stub domains, `qubes-core-admin/templates/libvirt/xen.xml:196-197`, not HVM stub domains). Guest cannot grant itself foreign-mapping privileges.
  - `CONFIG_MEM_SHARING`: **not built** in Qubes Xen (`r43/xen/.config`).

- **Ratings:**
  - `defect: high` — Unconditional `arch.pv`/`arch.hvm` union type confusion, host memory corruption, and hypervisor crash when `hvm_unmap_guest_frame(..., permanent=1)` unmaps a `p2m_map_foreign` PV page or `p2m_ram_shared` `dom_cow` page, plus wrong-domain `write_map` leak/corruption for foreign HVM pages.
  - `trigger under Qubes defaults: low` — Requires nested virtualisation (off by default in Qubes) combined with either a `p2m_map_foreign` mapping in an HVM domain (Qubes uses PV64 stub domains, not HVM stub domains) or `CONFIG_MEM_SHARING` (disabled in Qubes Xen).
