# Upstream Xen (`xen.git`) Security Reporting Review and Reference Diffs

**Update (10 December 2026, post-VT-d boot proof):** Three Xen findings in the repository now meet all four bars and have been reported to `security@xenproject.org` with booted hypervisor traces and `-Wall -Werror` `staging` reference diffs: (1) the `ioreq` legacy GFN freed-page P2M mapping bug (`11325`, [Trace 33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)), (2) the HVM straddling MMIO `vioapic` NULL-dereference host crash (`p1-xen-419/0012`, [Trace 40](../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)), and (3) `XEN_DOMCTL_bind_pt_irq` out-of-bounds PCI `device`/`intx` Ring -1 `#GP` hypervisor crash (`s1-xen-boot/0012`, newly demonstrated on booted `xen.git` `staging` `12bd238473c9` `CONFIG_DEBUG=n` with Intel VT-d in [Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt), [`staging-03-passthrough-pt-irq-bounds.diff`](../../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff)).

---

## 1. Upstream `xen.git` State, Support Window, and XSA Cross-Check (10 Dec 2026)

We cloned and audited upstream `https://gitlab.com/xen-project/xen.git` and checked all advisories on `https://xenbits.xenproject.org/xsa/` through `XSA-551` (checked 12 December 2026).

| Branch | Tip Commit (`2026-12-10`) | `Xen-Version` (`SUPPORT.md`) | `Security-Support-Until` | Status |
|---|---|---|---|---|
| `staging` / `master` | `0bb2cc5cde1d` (`2026-12-09`) | `4.23-unstable` | Unreleased development tree | Active target for fixes |
| `stable-4.22` | `c12ce0d13ffa` (`2026-12-09`) | `4.22` | `2031-07-30` | Security-supported |
| `stable-4.21` | `aaa742049c33` (`2026-12-09`) | `4.21` | `2030-11-19` | Security-supported |
| `stable-4.20` | `b2ebc331cb62` (`2026-12-09`) | `4.20` | `2030-03-05` | Security-supported |
| `stable-4.19` | `1d0012de0d4c` (`2026-12-09`) | `4.19` | `2029-07-29` | Security-supported |
| `stable-4.18` | `02c59001cd4f` (`2026-12-09`) | `4.18` | `2028-11-16` | Security-supported |
| `stable-4.17` | `2f3bba0c0021` (`2026-12-09`) | `4.17` | `2027-12-12` | Security-supported |
| `stable-4.16` and older | `b15e1f079549` (`2024-12-04`) | `<= 4.16` | `<= 2024-12-02` | End-of-life |

### Upstream XSAs and commits that already supersede patches in the tracker

- **`XSA-542` (`2026-12-03`, `CVE-2026-142563`):** Fixed `VCVTPS2PH` missing `get_fpu()` across `staging` (`6cae305818`) and `stable-4.17..4.22` (`stable-4.19` `4f277b418b`), superseding `11327-06-xen-419-x86-emul-vcvtps2ph-get-fpu.patch`.
- **`XSA-543` (`2026-12-03`, `CVE-2026-142564`):** Fixed `replace_grant_p2m_mapping()` read-only vs writable grant type checking across `staging` (`a1bb3efd35`) and `stable-4.17..4.22` (`stable-4.19` `e1ceabe19e`), superseding `11327-01-xen-419-hvm-grant-replace-p2m-type.patch`.
- **`XSA-548` (`2026-12-09`, `CVE-2026-142565`):** Fixed `arch_domain_soft_reset()` `shared_info` page reference underflow across `staging` (`13bb384d4a`) and `stable-4.17..4.22` (`stable-4.19` `1d0012de0d`), superseding `11327-04-xen-419-soft-reset-shared-info-refcount.patch`.
- **`XSA-549` (`2026-12-11`, `CVE-2026-142566`):** Fixed the HVM straddling MMIO access to the vIO-APIC window across `staging` (`0822fd6794`) and the stable branches (`stable-4.19` `37d0932fff`), superseding `p1-xen-419/0012`, `staging-02` and `stable-4.19-02`. Upstream refuses the access instead of crashing the guest.
- **`XSA-550` (`2026-12-11`, `CVE-2026-142567`):** Fixed the compat `XENMEM_increase_reservation` `BUG_ON` across `staging` (`5bbc5247c3`) and the stable branches (`stable-4.19` `272fc1e923`), superseding `11327-03`.
- **`XSA-551` (`2026-12-11`, `CVE-2026-142568`):** Fixed PV emulation without `addr_size`/`cpu_policy` across `staging` (`2bd1a40c2a`) and the stable branches (`stable-4.19` `43da705865`), superseding `11327-05` (upstream also fixes three more paths).
- None of XSA-542 to XSA-551 credits this audit. XSA-542, 543 and 548 to 550 credit an automated scan run by AMD; 548 to 551 add Anthropic's OSS-Scanner service.
- **Public `staging` commits without an XSA:**
  - `867580e850` (`2026-12-09`, `x86emul: add get_fpu() to FEMMS handling`, plus `d0a66e4024`) fixed `FEMMS` on `staging` (`s1-xen-boot/0006`, not yet backported to `stable-4.17..4.22`).
  - `5b1185cf2602` (`unlzma: avoid UB shift`) is already in `staging` and `stable-4.22` (`p1-xen-419/0005`).
  - `d63b2c60f7e8` (`x86/HVM: restrict use of pinned cache attributes...`) is already in `staging`, `stable-4.22`, and `stable-4.21` (`p1-xen-419/0014`).
  - `ca76983599` (`x86/PoD: replace p2m_is_ram() uses`) switched `p2m_pod_zero_check*()` to `p2m_is_pageable()` in `staging` and `stable-4.20..4.22` (half of `11327-08`).
  - `69e8aaf9cc` (`xen: Drop xenoprofile support`) removed `xenoprof` in `staging` and `stable-4.22` (`p1-xen-419/0003`).
- `XSA-533`, `XSA-534`, and `XSA-536..541` remain embargoed until `2026-12-15 12:00 UTC`; their titles are not yet public.

---

## 2. Specific Boundary and Reachability Verifications

### 2.1 `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq` (`s1-xen-boot/0012`) in upstream `xen.git`

We traced `XEN_DOMCTL_bind_pt_irq` and `XEN_DOMCTL_unbind_pt_irq` on `staging` (`0bb2cc5cde1d`) and `stable-4.19` (`1d0012de0d`). They are **not** `dom0`-only (`XSM_PRIV`):

1. In `do_domctl()` (`xen/common/domctl.c:543-547`), both commands dispatch directly to `arch_do_domctl()` and jump to `domctl_out_unlock_rcuonly` **before** `xsm_domctl(XSM_PRIV, d, op)` at line `554`.
2. In `xsm_domctl()` (`xen/include/xsm/dummy.h:155-168` and `xen/xsm/flask/hooks.c:680-693`), both commands hit `ASSERT_UNREACHABLE(); return -EILSEQ;`.
3. In `arch_do_domctl()` (`xen/arch/x86/domctl.c:624, 662`), Xen checks `xsm_pt_irq_binding(XSM_DM_PRIV, d, bind, ...)` (named `xsm_bind_pt_irq` on `stable-4.19`). Under `xsm_default_action()`, `XSM_DM_PRIV` succeeds whenever `current->domain->target == d` (the device-model stubdomain).
4. In upstream `xen.git`, the stubdomain also passes `irq_access_permitted(currd, irq)` for passed-through PCI devices. Upstream `pci_add_dm_done()` (`tools/libs/light/libxl_pci.c:1395-1413`) grants legacy INTx permission, and MSI creation (`create_irq(NUMA_NO_NODE, true)` in `xen/arch/x86/irq.c:3036`) grants access to `current->domain`.
5. Upstream `XSA-509` (`2026-09-08`, `CVE-2026-62437`, commit `328a146143`) fixed a dying-domain leak in `pt_irq_create_bind()` on this exact `XEN_DOMCTL_bind_pt_irq` device-model path.

**Verdict on `s1-xen-boot/0012` (updated 10 Dec 2026):** **PASSES ALL FOUR BARS — REPORTED TO `security@xenproject.org`.** Booting `xen.git` `staging` `12bd238473c9` (`CONFIG_DEBUG=n`) under QEMU `q35` + `-device intel-iommu,intremap=on,caching-mode=on` ([Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt)) confirmed that unprivileged `d2` (`XSM_DM_PRIV` target `d1`, GSI 11 granted) calling `XEN_DOMCTL_bind_pt_irq(d1, machine_irq=11, PT_IRQ_TYPE_PCI, dev=127, intx=3)` followed by two guest slave-PIC EOIs (`outb 0x63, 0xa0`) clears bit 63 of `hvm_irq->dpci` (`0xffff8300... -> 0x7fff8300...`) and crashes Xen in Ring -1 (`FATAL TRAP: vec 13, #GP[0000]` at `hvm_dpci_eoi+0x263`), while [`staging-03-passthrough-pt-irq-bounds.diff`](../../patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff) returns `-22` (`-EINVAL`) and survives.

### 2.2 2-vCPU HVM vPIC `BUG_ON` (`p1-xen-419/0001`) on `staging` (`0bb2cc5cde1d`)

We inspected `xen/arch/x86/hvm/vpic.c`, its VM-exit port-I/O callers, `struct hvm_hw_vpic`, and the compiled `CONFIG_DEBUG=n` `vpic.o` disassembly on `staging` (`0bb2cc5cde1d`):

1. **Still present in `staging`:** `vpic_ioport_read()` (`xen/arch/x86/hvm/vpic.c:338-350`) still tests and clears `vpic->poll = 0` without `vpic_lock(vpic)` across `staging` and `stable-4.17..4.22`.
2. **Not gated or serialized in release builds:**
   - Every standard x86 HVM domU enables `has_vpic(d)` (`XEN_X86_EMU_VPIC`) and registers `vpic_intercept_pic_io` on ports `0x20..0x21` and `0xa0..0xa1`.
   - Neither VMX (`EXIT_REASON_IO_INSTRUCTION` -> `handle_pio()`) nor SVM (`VMEXIT_IOIO` -> `handle_pio()`) nor `hvmemul_do_io()` -> `hvm_io_intercept()` acquires any per-domain lock before `vpic_intercept_pic_io()`.
   - In release-build `staging` `vpic.o` (`CONFIG_DEBUG=n`), `vpic_intercept_pic_io+0x63` loads bitfield byte `+5` (`0x29d(%r13,%r14,8)`) unlocked, and `+0x2b6` stores the stale byte back unlocked before calling `vpic_intack()`.
   - Inside `vpic_intack()`, `BUG_ON(irq < 0)` is compiled into release builds (`udb` opcode `0xd6` at `vpic_intack+0xc0` and `+0xc8` on `staging`; `ud2` on `stable-4.19`).
3. **Narrow race window:** In `struct hvm_hw_vpic` (`xen/include/public/arch-x86/hvm/save.h:294-340`), `int_output` is a separate `uint8_t` at offset `+7`, not a bitfield in byte `+5`. Hitting `BUG_ON(irq < 0)` requires vCPU B to set `special_mask_mode` (or write ICW1/ICW4) under `vpic_lock` during vCPU A's **6-instruction** load-to-store window (`+0x63` to `+0x2b6`).
4. **Verdict on `p1-xen-419/0001`:** Passes **Bar 1**, **Bar 2**, and **Bar 4**, and is genuinely un-gated in release builds, **but fails Bar 3**. It was only proven in a userspace forced-interleaving (`mprotect`) harness and binary disassembly, never triggered on a booted hypervisor.

### 2.3 Device-model stubdomains (`XSM_DM_PRIV`) in `SUPPORT.md` vs `AGENTS.md`

Top-level `AGENTS.md` §5.1 (`16f1eff127`) states that defects requiring device-model or stubdomain privileges over a target domain are handled publicly as ordinary defence-in-depth bugs. However, `AGENTS.md` line 20 explicitly states that `SUPPORT.md` wins whenever the two documents disagree. `SUPPORT.md` marks device-model stubdomains `Supported, with caveats`, excluding only bugs that affect the stubdomain itself or its own serviced guest. Recent advisories (`XSA-506` on `2026-07-28` and `XSA-509` on `2026-09-08`) confirm that stubdomain-reachable hypervisor memory leaks, information leaks, and host escapes receive XSAs. Furthermore, `11325` works on a single IOREQ server (`ioservid=0` or `1`) and does not depend on the experimental multi-emulator feature. Therefore, `11325` passes **Bar 2**.

---

## 3. Per-Candidate Eligibility Matrix (`security@xenproject.org` Four-Bar Gate)

All four bars must pass for a report to `security@xenproject.org`:
- **Bar 1:** Present today on upstream `xen.git` `staging` (`0bb2cc5cde1d`) or security-supported `stable-4.17..4.22` (not Qubes-only, and not already fixed upstream or in an XSA).
- **Bar 2:** Inside Xen's `SUPPORT.md` security boundary (reachable by an unprivileged guest or a deprivileged device-model stubdomain, and not `dom0`-only `XSM_PRIV`, boot-time input, or `DEBUG`/`EXPERT`).
- **Bar 3:** Demonstrated end-to-end with verified security impact on a booted Xen hypervisor.
- **Bar 4:** Reference patch compiles cleanly with `-Werror` on `xen.git` `staging` and `stable-4.19`.

### 3.1 `patches/verified/xen-qemu/` (12 `xen.git` patches; 6 non-`xen.git` patches noted below)

| Patch File | Upstream Component & Defect Summary | Bar 1 (Upstream) | Bar 2 (`SUPPORT.md`) | Bar 3 (Booted Proof) | Bar 4 (`-Werror`) | Eligible? |
|---|---|---|---|---|---|---|
| **`11325-xen-419-ioreq-p2m-uaf.patch`** | `x86/hvm/ioreq`, `common/ioreq`: enabling an IOREQ server before mapping legacy GFNs (or decreasing reservation before disable/destroy) re-inserts a freed domheap MFN as `p2m_ram_rw` in target HVM EPT/NPT and IOMMU | **PASS** (`4.5..staging`) | **PASS** (`XSM_DM_PRIV` stubdomain -> host/cross-domain R/W) | **PASS** (Traces 23 & 33 booted pre/post proof) | **PASS** (`staging` & `stable-4.19`, debug & release) | **YES (#1)** |
| `11327-01-xen-419-hvm-grant-replace-p2m-type.patch` | `x86/hvm/grant_table`: missing RO vs RW P2M type check on grant unmap | **FAIL** (Fixed in **XSA-543**, `a1bb3efd35`) | PASS | FAIL (model only) | N/A | **NO** |
| `11327-02-xen-419-vcpu-time-area-uaf.patch` | `x86/domain`, `common/domain`: remote-vCPU `force_update_vcpu_system_time()` UAF race | **PASS** (`4.18..staging`) | **PASS** (multi-vCPU guest) | **FAIL** (model only; not tested on booted Xen) | Applies cleanly | **NO** |
| `11327-03-xen-419-compat-memory-increase-reservation-xlat.patch` | `common/compat/memory`: uninitialized compat xlat buffer `BUG_ON` on `XENMEM_increase_reservation` for translated guests | **FAIL** (Fixed in **XSA-550**, `5bbc5247c3`) | **PASS** (32-bit/compat HVM/PVH guest) | **FAIL** (model only; not tested on booted Xen) | Applies cleanly | **NO** |
| `11327-04-xen-419-soft-reset-shared-info-refcount.patch` | `x86/domain`: `arch_domain_soft_reset()` `shared_info` page refcount underflow | **FAIL** (Fixed in **XSA-548**, `13bb384d4a`) | PASS | FAIL (model only) | N/A | **NO** |
| `11327-05-xen-419-pv-sw-interrupt-addr-size.patch` | `x86/pv/emul-priv-op`: uninitialized `addr_size` / `cpu_policy` in `pv_emulate_sw_interrupt()` | **FAIL** (Fixed in **XSA-551**, `2bd1a40c2a`) | Conditional (64-bit PV guest with I/O port privilege) | **FAIL** (model only; not tested on booted Xen) | Applies cleanly | **NO** |
| `11327-06-xen-419-x86-emul-vcvtps2ph-get-fpu.patch` | `x86_emulate`: missing `get_fpu()` before `VCVTPS2PH` | **FAIL** (Fixed in **XSA-542**, `6cae305818`) | PASS | FAIL (model only) | N/A | **NO** |
| `11327-07-xen-419-ioreq-require-mapped-page.patch` | `common/ioreq`: enabling an unmapped IOREQ server allows NULL dereference in `ioreq_send()` | **PASS** (`4.17..staging`) | **PASS** (`XSM_DM_PRIV` stubdomain) | **FAIL** (post-fix `EINVAL` seen in Trace 33, but pre-fix `ioreq_send()` crash never run on booted Xen) | Applies cleanly | **NO** |
| `11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch` | `x86/mm/p2m-{pod,ept,pt}`: PoD `p2m_is_pageable()` check and L1 superpage overwrite `p2m_entry_modify()` accounting | **PARTIAL** (PoD part fixed in `4.20..staging` by `ca76983599`; L1 free unfixed) | Conditional (`XSM_DM_PRIV` + PoD) | **FAIL** (model only; not tested on booted Xen) | Conflicts on `4.20..staging` | **NO** |
| `11327-09-xen-419-gnttab-ro-and-ioreq-write-guard.patch` | `common/grant_table`: reject writable grant ops on `p2m_ram_ro` / `p2m_ioreq_server` and handle `-EPERM` | **PASS** (`4.17..staging`) | **PASS** (HVM/PVH guest `GNTTABOP_copy`) | **FAIL** (model only; not tested on booted Xen) | Applies cleanly | **NO** |
| `h10-02-xen-419-physmap-m2p-race.patch` | `x86/mm/physmap`, `common/grant_table`: hold page reference across `set_gpfn_from_mfn()` in `guest_physmap_add_page()` | **PASS** (`4.17..staging`) | **PASS** (PV domain concurrent `decrease_reservation` M2P race) | **FAIL** (`pthreads` model only; not tested on booted Xen) | Applies cleanly | **NO** |
| `11327-xen-419-xenstored-domain-uaf.patch` | `tools/xenstored`: dangling `conn->in` in `domain_conn_reset()` and wrong `talloc_free()` in `do_release()` (with `p1/0010,0017,0018`) | **PASS** (`4.17..staging`, minor rebase on `4.21+`) | **PASS** (C `xenstored` supported; HVM soft-reset + stubdom) | **FAIL** (userspace ASan harness only; no booted soft-reset UAF proof) | Needs rebase on `staging` | **NO** |

*(Non-`xen.git` files in `xen-qemu/`: `11326a..d` target QEMU `9.0.2`, and `11326e` targets Qubes GUI `double-buffer.c`.)*

### 3.2 `patches/verified/saturation/s1-xen-boot/` (17 `xen.git` patches; 3 GRUB2 patches noted below)

| Patch File | Upstream Component & Defect Summary | Bar 1 (Upstream) | Bar 2 (`SUPPORT.md`) | Bar 3 (Booted Proof) | Bar 4 (`-Werror`) | Eligible? |
|---|---|---|---|---|---|---|
| `0001-amd-vi-use-requestor-ID-when-allocating-MSI-HPET-IRT.patch` | `passthrough/amd`: pass IVRS alias `req_id` instead of raw `bdf` to `alloc_intremap_entry()` | **PASS** (rebase `hpet_sbdf.sbdf` on `4.21+`) | Conditional (requires IVRS-aliased passthrough PCI device) | **FAIL** (not tested on booted Xen / AMD-Vi hardware) | Needs rebase on `staging` | **NO** |
| `0002-x86-vmx-do-not-skip-INVEPT-in-vmx_vmenter_helper-whe.patch` | `x86/hvm/vmx`: run `INVEPT` in `vmx_vmenter_helper()` even when `!cpu_has_vmx_vpid` (`vpid=0`) | **PASS** (`4.17..staging`, reduced context on `staging`) | Conditional (requires `vpid=0` boot flag or CPU without VPID) | **FAIL** (not tested on booted Xen) | Applies with reduced context | **NO** |
| `0003-VT-d-fix-primary-fault-register-bounds-in-fault-hand.patch` | `passthrough/vtd`: off-by-one `>=` wrap on FRCD fault index and `* PRIMARY_FAULT_REG_LEN` in `clear_fault_bits()` | **PASS** (`4.17..staging`) | Conditional (requires `FRO + N*16 == PAGE_SIZE` hardware + N faults) | **FAIL** (not tested on booted Xen) | Applies cleanly | **NO** |
| `0004-VT-d-check-device-count-before-reading-scope.devices.patch` | `passthrough/vtd`: test `idx < devices_cnt` before reading `rmrr->scope.devices[idx]` | **PASS** (`4.17..staging`) | **FAIL** (boot/`dom0` ACPI RMRR walk; in-heap read, no impact) | **FAIL** (userspace test only) | Applies cleanly | **NO** |
| `0005-iommu-x86-fix-OOM-dangling-pointer-in-init_apic_pin_.patch` | `passthrough/{vtd,amd}`: `XFREE(apic_pin_2_ir_idx)` and quarantine OOM `page_to_mfn(NULL)` guard | **PASS** (`4.17..staging`) | **FAIL** (boot/`dom0` OOM hygiene only) | **FAIL** (userspace test only) | Applies cleanly | **NO** |
| `0006-x86-emul-acquire-MMX-FPU-context-and-use-stub-for-FE.patch` | `x86_emulate`: acquire `get_fpu(X86EMUL_FPU_mmx)` for `FEMMS` | **FAIL on `staging`** (Fixed by `867580e850` on `2026-12-09`; unbackported on `4.17..4.22`) | Conditional (legacy AMD 3DNow! Family 10h/12h hosts only) | **FAIL** (userspace harness only) | Superseded on `staging` | **NO** |
| `0007-x86-emul-clear-VEX.W-outside-64-bit-mode-for-VPCMPES.patch` | `x86_emulate`: clear `vex.w` outside 64-bit mode for `VPCMPESTRM`/`VPCMPESTRI` | **PASS** (`4.17..staging`, reduced context on `staging`) | **FAIL** (guest-internal `EFLAGS` emulation accuracy only) | **FAIL** (userspace harness only) | Applies with reduced context | **NO** |
| `0008-x86-svm-avoid-shift-by-64-undefined-behaviour-in-svm.patch` | `x86/hvm/svm`: guard `osvw_length < 64` before `1ULL << osvw_length` | **PASS** (`4.17..staging`) | **FAIL** (host boot CPU init hygiene only) | **FAIL** (userspace test only) | Applies cleanly | **NO** |
| `0009-libelf-clear-elf-xdest_base-on-error-paths-in-elf_lo.patch` | `common/libelf`: clear `elf->xdest_base` on `elf_load_bsdsyms()` error paths | **PASS** (`4.17..staging`) | **FAIL** (PVH `dom0` boot loader hygiene only) | **FAIL** (userspace test only) | Applies cleanly | **NO** |
| `0010-tools-libs-guest-xen-lz4-verify-LZ4-output-length-an.patch` | `tools/libs/guest`, `common/lz4`: verify LZ4 output size and fix `offset == 0` / alignment UB | **PASS** (needs rebase on `4.22..staging` after `38492dc098` / `3e32b4d974`) | Conditional (only if deprivileged guest kernel loader decodes untrusted LZ4) | **FAIL** (userspace harness only) | Needs rebase on `staging` | **NO** |
| `0011-tools-libs-guest-fix-bounds-shift-UB-and-p2m_pfns-in.patch` | `tools/libs/guest`: `xc_inflate_buffer()` short-input bounds, `page_shift < 32`, `expand_p2m()` init | **PASS** (`4.17..staging`) | **FAIL** (`dom0` migration/build toolstack input; except deprivileged PV kernel gzip) | **FAIL** (userspace harness only) | Applies cleanly | **NO** |
| `0012-x86-passthrough-validate-PCI-device-intx-bounds-and-.patch` | `x86/domctl`, `passthrough/x86/hvm`: validate `u.pci.device <= 0x1f` and `u.pci.intx <= 3` in `bind/unbind_pt_irq` | **PASS** (`4.17..staging`, reduced context on `staging`) | **PASS** (`XSM_DM_PRIV` PCI stubdomain Ring -1 heap OOB bit set/clear) | **FAIL** (source + `pahole` only; never demonstrated on booted Xen) | Applies with reduced context | **NO** |
| `0013-VT-d-AMD-Vi-fix-initial-fault-event-index-bounds-and.patch` | `passthrough/{vtd,amd}`: clamp initial hardware FRI, check NULL ME DRHD, check `code > 0` | **PASS** (`4.17..staging`) | **FAIL** (defensive against malformed IOMMU hardware/ACPI registers) | **FAIL** (not tested live) | Applies cleanly | **NO** |
| `0014-libelf-xen-unlz4-fix-unaligned-loads-header-overflow.patch` | `common/libelf`, `common/unlz4`: unaligned ELF reads, `phoff`/`shoff` wrap, `unlz4` chunk header bounds | **PASS** (`4.18..staging`) | **FAIL** (boot-time `dom0` kernel / PV loader hardening) | **FAIL** (userspace harness only) | Applies cleanly | **NO** |
| `0015-tools-libs-guest-fix-PV-restore-unallocated-P2M-NULL.patch` | `tools/libs/guest`: PV restore NULL P2M checks and `XG_MAX_MODULES` bounds | **PASS** (`4.17..staging`) | **FAIL** (`dom0`-trusted `xl restore` stream and module list) | **FAIL** (userspace test only) | Applies cleanly | **NO** |
| `qubes-vmm-xen-r43-1011-domctl-lock-leak.patch` & `xen-4.19-domctl-createdomain-lock-leak.patch` | `common/domctl`: release `domctl_lock` on `XEN_DOMCTL_createdomain` errors in Qubes patch `1011` | **FAIL** (Qubes-only patch `1011`; absent upstream) | **FAIL** (`XEN_DOMCTL_createdomain` is `dom0`-only `XSM_PRIV`) | Live nested hang proof (Qubes tree only) | N/A upstream | **NO** |

*(Non-`xen.git` files in `s1-xen-boot/`: `grub-upstream-kern-xen-cmdline-alloc-failure.patch`, `qubes-grub2-r43-1120-1121-txt-acm-processor-list.patch`, and `qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch` target GRUB2.)*

### 3.3 `patches/verified/post-saturation/p1-xen-419/` (19 `xen.git` patches)

| Patch File | Upstream Component & Defect Summary | Bar 1 (Upstream) | Bar 2 (`SUPPORT.md`) | Bar 3 (Booted Proof) | Bar 4 (`-Werror`) | Eligible? |
|---|---|---|---|---|---|---|
| `0001-x86-vPIC-clear-the-poll-flag-under-the-vPIC-lock.patch` | `x86/hvm/vpic`: unlocked `vpic->poll` bitfield clear races concurrent OCW3/ICW write -> `vpic_intack()` `BUG_ON(irq < 0)` | **PASS** (`4.17..staging`) | **PASS** (`>= 2`-vCPU x86 HVM guest; un-gated in release builds) | **FAIL** (forced-interleaving userspace harness + disassembly only; 6-insn race never triggered on booted Xen) | **PASS** (`staging` & `stable-4.19`) | **NO** |
| `0002-compat-memory-rate-limit-the-XENMEM_exchange-transla.patch` | `common/compat/memory`: unthrottled `printk()` on `XENMEM_exchange` order delta `>= 10` | **PASS** (`4.17..staging`) | Borderline (32-bit/compat guest log flood; `sync_console` unsupported) | **FAIL** (nested test called from PVH `dom0`, counting 2,000 log lines with no host stall or DoS shown) | Applies cleanly | **NO** |
| `0003-xenoprof-do-not-log-unconditionally-from-xenoprof_re.patch` | `common/xenoprof`: unthrottled `printk()` in `xenoprof_reset_buf()` | **FAIL on `staging`/`4.22`** (removed by `69e8aaf9cc`; `4.17..4.21` only) | **FAIL** (`XENOPROF` is `EXPERT` / unsupported in `SUPPORT.md`) | **FAIL** (PV `dom0` caller log count only) | N/A on `staging` | **NO** |
| `0004-x86-vpt-do-not-index-vpic-with-an-IO-APIC-GSI-in-pt_.patch` | `x86/hvm/vpt`: check `pt->source == PTSRC_isa` before indexing `vpic[isa_irq >> 3]` | **PASS** (`4.17..staging`) | **FAIL** (1-byte in-struct read used only in timer vector comparison; no security impact) | **FAIL** (userspace UBSan only) | Applies cleanly | **NO** |
| `0005-unlzma-avoid-UB-shift.patch` | `common/unlzma`: unsigned `read_int()` shift | **FAIL** (Already in `staging` & `4.22` as `5b1185cf2602`) | **FAIL** (boot-time `dom0` image only) | **FAIL** (userspace UBSan only) | Already applied | **NO** |
| `0006`..`0009`, `0011`, `0019` (`unlzma`, `bunzip2`, `lz4`/`unlz4`) | `common/{unlzma,bunzip2,unlz4,lz4}`: boot decompressor bounds and shift-UB hardening (6 patches) | **PASS** (`0011` stacked on `s1/0010,0014`) | **FAIL** (boot-time `dom0` kernel/initramfs images only; Linux `libxenguest` uses system libraries) | **FAIL** (userspace fuzzer harnesses only) | `0006..0009,0019` apply cleanly | **NO** |
| `0010-tools-xenstored-drop-pending-request-accounting-and-.patch` | `tools/xenstored`: detach `ref_list`, `delayed`, and `target` in `disconnect_domain()` | **FAIL** (Fixes regression in our own `11327-xenstored` patch) | Companion to `11327-xenstored` | **FAIL** (userspace ASan harness only) | Stacked on `11327-xenstored` | **NO** |
| **`0012-x86-hvm-reject-straddling-MMIO-accesses-after-domain.patch`** | `x86/hvm/{intercept,vioapic}`: `hvm_mmio_accept()` returns `true` after `domain_crash()`, crashing release-build Xen at `NULL+0x18` in `vioapic_write()`/`vioapic_read()` | **FAIL** (Fixed in **XSA-549**, `0822fd6794`; open in `4.9..staging` until 11 Dec 2026) | **PASS** (1-vCPU unprivileged x86 HVM guest -> deterministic Ring -1 host crash) | **PASS** (Trace 40 booted `CONFIG_DEBUG=n` Xen 4.19.6 pre-fix Ring -1 panic -> post-fix survival) | **PASS** (`staging` & `stable-4.19`, debug & release) | **YES (#2)** |
| `0013-x86-msi-RCU-protect-pdev-msi_list-walks-and-verify-d.patch` | `x86/hvm/vmsi`, `x86/msi`: RCU-protect `pdev->msi_list` walks and verify `desc->msi_desc == msi_desc` in `msixtbl_write()` | **PASS** (`4.17..staging`, minor `asm/msi.h` rebase on `4.21+`) | **PASS** (HVM guest with passthrough MSI-X device racing teardown) | **FAIL** (userspace race test only; never triggered on booted Xen) | Needs minor rebase on `staging` | **NO** |
| `0014-x86-HVM-restrict-use-of-pinned-cache-attributes-as-w.patch` | `x86/hvm/mtrr`: backport of `d63b2c60f7e8` plus early `if ( rc ) return rc;` before `WBINVD` | **FAIL on `staging`/`4.22`/`4.21`** (`d63b2c60f7e8` already upstream; extra 2-line error guard unverified live) | Conditional (`XSM_DM_PRIV` cache flush slowdown, fixed publicly upstream) | **FAIL** (userspace test only) | Superseded on `staging` | **NO** |
| `0015-hypfs-allocate-per-call-path-buffer-in-do_hypfs_op.patch` | `common/hypfs`: per-call `xmalloc_array()` path buffer in `do_hypfs_op()` | **PASS** (`4.17..staging`) | **FAIL** (`dom0`-only `xsm_hypfs_op(XSM_PRIV)`) | **FAIL** (userspace TSan test only) | Applies cleanly | **NO** |
| `0016-x86-mtrr-save-each-variable-range-MTRR-instead-of-re.patch` | `x86/hvm/mtrr`: save `m->var_ranges[i]` instead of repeating range `0` | **PASS** (`4.18..staging`) | **FAIL** (functional HVM save/migration bug; no security impact) | **FAIL** (userspace test only) | Applies cleanly | **NO** |
| `0017` & `0018` (`tools/xenstored` orphaned tx keys, `check_store` guard, `lu_abort_for_conn`) | `tools/xenstored/{core,domain,lu}`: clean orphaned transaction keys, guard `check_store()` re-entrancy, abort live update on ignored ring conn | **PASS** (`4.17..staging`, stacked on `11327-xenstored` + `0010`) | Conditional (`dom0` live-update / store recovery paths) | **FAIL** (userspace ASan harnesses only) | Stacked on `11327-xenstored` | **NO** |

*(Completeness note on `patches/verified/userspace-c/`: `11327b-xen-419-libxenvchan-init-cleanup.patch` and `m2-04-xen-419-vchan-socket-proxy.patch` primarily fix defects in Qubes patches `0602` and `0607`. `libxl-qmp-01-xen-419-qmp-txbuf-guard.patch` is a stubdomain-to-`libxl` `assert()` hardening fix tested only in a userspace harness. None meets Bar 3.)*

---

## 4. Xen Upstream Process, DCO `Signed-off-by:`, and AI Policy Rules

We verified `CONTRIBUTING`, `SUPPORT.md`, `docs/process/sending-patches.pandoc`, top-level `AGENTS.md` (`16f1eff127` and `5a6de28c70da`), and the Xen Project Security Policy (`https://xenproject.org/developers/security-policy/`, v3.30):

1. **Already-public vulnerabilities still go to `security@xenproject.org`, NOT `xen-devel@lists.xenproject.org`:**
   - The Xen Security Problem Response Process asks discoverers to email all security-supported vulnerabilities to `security@xenproject.org`, even if already public. When an issue is already public, Xen skips only the private embargo and pre-release phase.
   - Recent December 2026 advisories (`XSA-542`, `XSA-543`, and `XSA-548`) follow this exact path, publishing backports across `stable-4.17..4.22` with `NOTE REGARDING LACK OF EMBARGO: The issue was (also) reported in public.`
   - Posting an unfixed vulnerability directly to `xen-devel` is prohibited by `AGENTS.md` §1 and §5. Open each email to `security@xenproject.org` by stating that the findings are already public on GitHub because third-party AI APIs processed the audit, so no embargo is requested.

2. **Send one email per independent vulnerability (two separate emails):**
   - Each XSA tracks one independent defect with its own CVE, affected-version range (`4.5+` vs `4.9+`), privilege boundary (`XSM_DM_PRIV` stubdomain vs unprivileged HVM guest kernel), and patch set.
   - Sending two separate plain-text emails lets the Xen Security Team open distinct ticket threads and issue separate advisories without mixing unrelated subsystems.

3. **DCO `Signed-off-by:` when reporting under a GitHub handle (`faycalbaklouti`) / Proton address:**
   - `CONTRIBUTING` and `docs/process/sending-patches.pandoc` require every committed patch to carry `Signed-off-by:`. Furthermore, `sending-patches.pandoc` requires a natural person's real legal name in `Signed-off-by:` (`no pseudonym`).
   - `sending-patches.pandoc` and `AGENTS.md` §1 also forbid AI tools from adding `Signed-off-by:`.
   - Meanwhile, `AGENTS.md` §5.4 notes that in a `security@xenproject.org` report, a proposed patch is optional reference material: *"The security team may use it, change it, or write another."*
   - **Recommended handling:** Omit `Signed-off-by:` from the reference diff in the `security@xenproject.org` email. State above the diff that it is provided unsigned under CC0-1.0 / public domain (and GPL-2.0-only compatible) because the reporter uses a GitHub handle rather than a legal name. Xen maintainers can then freely author, adapt, and sign off their own fix, and credit `faycalbaklouti` in the advisory text if appropriate.

4. **AI-contribution policy in `xen.git` (including `2026-12-09` commit `5a6de28c70da`):**
   - `sending-patches.pandoc` and `AGENTS.md` allow AI-assisted work when a human reviews it and takes responsibility. Commit messages must stand on technical arguments alone (`AGENTS.md` §3.4), and reports must state plainly what was built or booted (`AGENTS.md` §1, §3.3, §5.4).
   - **Important recent change (`5a6de28c70da`, `2026-12-09`):** Xen committers **removed the `Assisted-by:` commit-message tag** from `docs/process/sending-patches.pandoc` and `AGENTS.md` (following Linux's removal of the tag). Do **not** include `Assisted-by:` or bot `Co-authored-by:` tags in `xen.git` patches. One plain sentence in the email body noting that AI tools assisted the audit is sufficient.

---

## 5. `-Werror` Build Matrix and Tested `staging` (`0bb2cc5cde1d`) Reference Diffs

Every build below ran `make -C xen` with `gcc 13.3.0` and Xen's mandatory `-Wall -Werror` flags, confirmed via `make -C xen V=1` on all four modified `.c` files. Every build produced `xen/xen.gz` with zero warnings and exit code `0`.

| Upstream Branch & Commit | Applied Diff(s) | `CONFIG_DEBUG` | `-Werror` Result | Output `xen/xen.gz` SHA-256 |
|---|---|---|---|---|
| `staging` (`0bb2cc5cde1d`) | Baseline (unpatched) | `n` (release) | `PASS` (`rc=0`) | `b1f794324a8b05580b0eefe407b1da2dbe93f11101ba94b7163e891588234f74` |
| `staging` (`0bb2cc5cde1d`) | Candidate 1 (`ioreq` P2M UAF) | `n` (release) | `PASS` (`rc=0`) | `59f8908fc3903a80bf59ea43f2863884be3f3ef80f8e0daae831aa032d02c05d` |
| `staging` (`0bb2cc5cde1d`) | Candidate 2 (`hvm_mmio_accept` + `vioapic`) | `n` (release) | `PASS` (`rc=0`) | `8966120cac9dd53f65cb0eab5de70d834e6cd76829259656a0b2115d2af67d1c` |
| `staging` (`0bb2cc5cde1d`) | Candidate 1 + Candidate 2 | `y` (debug) | `PASS` (`rc=0`) | `28e3e107c5094066247da8b3bf81b16afd87a032866ebbbbbd7d952f92262de7` |
| `stable-4.19` (`1d0012de0d4c`) | Candidate 1 (`ioreq` P2M UAF) | `n` (release) | `PASS` (`rc=0`) | `e64812d6d00d20ba3e0020fe51b03cc8bf24a453220a23ae657b494f704d31ff` |
| `stable-4.19` (`1d0012de0d4c`) | Candidate 2 (`hvm_mmio_accept` + `vioapic`) | `n` (release) | `PASS` (`rc=0`) | `b607b41d14bb3b56f941e60b9aff65bacecfcbf3cda8a5f212581d0f1231572f` |
| `stable-4.19` (`1d0012de0d4c`) | Candidate 1 + Candidate 2 | `y` (debug) | `PASS` (`rc=0`) | `78923a68d12fa3ba4754b9f4fd319500a62fd600182817b28910cbfb69a4a005` |
| `staging` (`0bb2cc5cde1d`, `arm64`) | Candidate 1 (`ioreq` P2M UAF, `defconfig` & `CONFIG_IOREQ_SERVER=y`) | `n` & `y` | `PASS` (`rc=0`) | `3f53870ea4b93eb257d0ff33b765795735d5a74308ddc400143d868b34221b85` (`defconfig` `n`), `ed989316a57afe42a911226d907cdc4f819081f592e1bbae200aa724cf0b455f` (`defconfig` `y`), `546fe43421c0f431e1705321260a014069e3fb5e36f05602d4c284e2011b0009` (`CONFIG_IOREQ_SERVER=y`) |

Both diffs also apply with zero fuzz and zero offset conflicts across `stable-4.17` through `stable-4.22` and `staging`.

### 5.1 Reference Diff 1 (`staging` `0bb2cc5cde1d` — [`staging-01-ioreq-p2m-uaf.diff`](../../patches/verified/xen-upstream-staging/staging-01-ioreq-p2m-uaf.diff))

```diff
diff --git a/xen/arch/x86/hvm/ioreq.c b/xen/arch/x86/hvm/ioreq.c
index a5fa97e149..06ca446d6a 100644
--- a/xen/arch/x86/hvm/ioreq.c
+++ b/xen/arch/x86/hvm/ioreq.c
@@ -130,6 +130,7 @@ static void hvm_unmap_ioreq_gfn(struct ioreq_server *s, bool buf)
 
     destroy_ring_for_helper(&iorp->va, iorp->page);
     iorp->page = NULL;
+    iorp->p2m_removed = false;
 
     hvm_free_ioreq_gfn(s, iorp->gfn);
     iorp->gfn = INVALID_GFN;
@@ -175,12 +176,37 @@ static void hvm_remove_ioreq_gfn(struct ioreq_server *s, bool buf)
 {
     struct domain *d = s->target;
     struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
+    p2m_type_t p2mt;
+    mfn_t mfn;
+    int rc;
 
     if ( gfn_eq(iorp->gfn, INVALID_GFN) )
         return;
 
-    if ( p2m_remove_page(d, iorp->gfn, page_to_mfn(iorp->page), 0) )
+    /*
+     * Verify under the P2M lock that the GFN still maps iorp->page as an
+     * allocated RAM page before removing it.  Otherwise a concurrent
+     * guest_remove_page() may have cleared PGC_allocated, and re-adding the
+     * MFN in hvm_add_ioreq_gfn() would leave a freed page mapped in the P2M.
+     */
+    mfn = get_gfn_query(d, gfn_x(iorp->gfn), &p2mt);
+    if ( !p2m_is_ram(p2mt) ||
+         !mfn_eq(mfn, page_to_mfn(iorp->page)) ||
+         !(iorp->page->count_info & PGC_allocated) )
+    {
+        put_gfn(d, gfn_x(iorp->gfn));
+        domain_crash(d);
+        return;
+    }
+
+    rc = p2m_remove_page(d, iorp->gfn, mfn, 0);
+    put_gfn(d, gfn_x(iorp->gfn));
+
+    if ( rc )
         domain_crash(d);
+    else
+        iorp->p2m_removed = true;
+
     clear_page(iorp->va);
 }
 
@@ -193,8 +219,15 @@ static int hvm_add_ioreq_gfn(struct ioreq_server *s, bool buf)
     if ( gfn_eq(iorp->gfn, INVALID_GFN) )
         return 0;
 
+    if ( !iorp->p2m_removed )
+        return 0;
+
     clear_page(iorp->va);
 
+    iorp->p2m_removed = false;
+    if ( !(iorp->page->count_info & PGC_allocated) )
+        return -EINVAL;
+
     rc = p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw);
     if ( rc == 0 )
         paging_mark_pfn_dirty(d, _pfn(gfn_x(iorp->gfn)));
diff --git a/xen/common/ioreq.c b/xen/common/ioreq.c
index 4b321a5c61..33d993fc2f 100644
--- a/xen/common/ioreq.c
+++ b/xen/common/ioreq.c
@@ -764,6 +764,13 @@ static int ioreq_server_get_info(struct domain *d, ioservid_t id,
 
     if ( ioreq_gfn || bufioreq_gfn )
     {
+        if ( s->enabled &&
+             (!s->ioreq.page || (HANDLE_BUFIOREQ(s) && !s->bufioreq.page)) )
+        {
+            rc = -EBUSY;
+            goto out;
+        }
+
         rc = arch_ioreq_server_map_pages(s);
         if ( rc )
             goto out;
diff --git a/xen/include/xen/ioreq.h b/xen/include/xen/ioreq.h
index e86f0869fa..1cd8772705 100644
--- a/xen/include/xen/ioreq.h
+++ b/xen/include/xen/ioreq.h
@@ -27,6 +27,7 @@ struct ioreq_page {
     gfn_t gfn;
     struct page_info *page;
     void *va;
+    bool p2m_removed;
 };
 
 struct ioreq_vcpu {
```

### 5.2 Reference Diff 2 (`staging` `0bb2cc5cde1d` — [`staging-02-hvm-mmio-straddle-vioapic.diff`](../../patches/verified/xen-upstream-staging/staging-02-hvm-mmio-straddle-vioapic.diff))

```diff
diff --git a/xen/arch/x86/hvm/intercept.c b/xen/arch/x86/hvm/intercept.c
index da22c38676..bd7e4b3c8b 100644
--- a/xen/arch/x86/hvm/intercept.c
+++ b/xen/arch/x86/hvm/intercept.c
@@ -28,15 +28,18 @@ static bool cf_check hvm_mmio_accept(
     BUG_ON(handler->type != IOREQ_TYPE_COPY);
 
     if ( !handler->mmio.ops->check(current, first) )
-        return 0;
+        return false;
 
     /* Make sure the handler will accept the whole access. */
     last = ioreq_mmio_last_byte(p);
     if ( last != first &&
          !handler->mmio.ops->check(current, last) )
+    {
         domain_crash(current->domain);
+        return false;
+    }
 
-    return 1;
+    return true;
 }
 
 static int cf_check hvm_mmio_read(
diff --git a/xen/arch/x86/hvm/vioapic.c b/xen/arch/x86/hvm/vioapic.c
index 995fae7b3c..211c1c57a6 100644
--- a/xen/arch/x86/hvm/vioapic.c
+++ b/xen/arch/x86/hvm/vioapic.c
@@ -145,7 +145,11 @@ static int cf_check vioapic_read(
     HVM_DBG_LOG(DBG_LEVEL_IOAPIC, "addr %lx", addr);
 
     vioapic = addr_vioapic(v->domain, addr);
-    ASSERT(vioapic);
+    if ( !vioapic )
+    {
+        *pval = ~0UL;
+        return X86EMUL_UNHANDLEABLE;
+    }
 
     switch ( addr & 0xff )
     {
@@ -358,7 +362,8 @@ static int cf_check vioapic_write(
     struct hvm_vioapic *vioapic;
 
     vioapic = addr_vioapic(v->domain, addr);
-    ASSERT(vioapic);
+    if ( !vioapic )
+        return X86EMUL_UNHANDLEABLE;
 
     switch ( addr & 0xff )
     {
```
