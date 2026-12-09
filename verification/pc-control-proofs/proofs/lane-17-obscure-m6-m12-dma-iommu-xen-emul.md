# Lane 17e Cross-Boundary Program Counter (`PC` / `RIP`) Obscure-Mechanism Proof — Hardware DMA / IOMMU / EPT / Grant-Table Code-Page Isolation (`M6`) & Xen Ring -1 `x86_emulate` Stub / `pv_emulate_sw_interrupt` / VMX `vpid=0` Host-`RIP` Invariance (`M12`)

## 1. Plain-English Executive Summary

1. **M6a — `sys-usb` USB/IP DMA Flag Mismatch (`48-MEDIUM`, `p2-linux-618/0001..0003`): ZERO Cross-Domain Code Overwrite (`PC_CONTROLLED == 0`) Pre-Fix and Post-Fix via Two Independent Layers.**
   - **Layer 1 (Hardware VT-d / AMD-Vi Per-Domain IOMMU P2M Sandboxing — Active Pre-Fix & Post-Fix):** In Qubes OS 4.3.2, `sys-usb`'s PCIe USB host controller (`xhci_hcd` / `ehci_hcd`) is bound by Intel VT-d (`domain_context_mapping_one()` in `xen/drivers/passthrough/vtd/iommu.c:1477`) or AMD-Vi (`amd_iommu_set_root_page_table()` in `xen/drivers/passthrough/amd/pci_amd_iommu.c:178`, `0` indirect calls in `xen-syms`) strictly to `sys-usb`'s own per-domain IOMMU page table root (`hd->arch.vtd.pgd_maddr` or shared HAP EPT root `iommu_use_hap_pt(d)`). Furthermore, Xen hypervisor `.text`/`.rodata`/heap MFNs are explicitly stripped even from `dom0`'s IOMMU rangeset by `remove_xen_ranges(map)` in `arch_iommu_hwdom_init()` (`xen/drivers/passthrough/x86/iommu.c:488`). Therefore, even pre-fix when a `qvm-usb` client sets `USBIP_URB_NO_TRANSFER_DMA_MAP` (`0x4`, `p2/0001`) or `USBIP_URB_DMA_MAP_SG` on a control (`ep0`) pipe (`p2/0003`) so `urb->transfer_dma` stays `0` (bus address `0x0`), the USB controller is confined by the per-domain IOMMU page table from DMAing into Xen hypervisor `.text`, `dom0` memory, or any sibling qube's RAM.
   - **Layer 2 (Post-Fix `p2-linux-618/0001..0003` Kernel `usbip` Sanitization):** Post-fix `p2/0001` unconditionally strips `URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER` in both `usbip_pack_cmd_submit()` and `masking_bogus_flags()` so `usb_hcd_map_urb_for_dma()` always creates a fresh streaming IOMMU mapping (`transfer_dma != 0`); `p2/0002` reads stack-local `num_urbs` instead of freed `priv->num_urbs` (eliminating the `heap-use-after-free`); and `p2/0003` rejects negative wire lengths and scatterlists on control/isochronous pipes before URB submission.
2. **M6b — Xen Grant-Table & `ioreq` EPT + Shared IOMMU P2M Lifecycle (`#11327-01` / `XSA-543` / `QSB-126`, `#11327-09`, `PV-F2` `xenbus`, `#11325`): `0` Indirect Branches in Audited Hypervisor Functions (Hypervisor `RIP` Control Not Demonstrated; `!SEPARATE_XENHEAP` Reuse Not Tested), and Pre-Fix `Class D` Stale EPT/IOMMU Writable Aliases Closed Post-Fix.**
   - Static ELF CFG verification (`elf_cfg_check.py`) of compiled `xen-syms` (`4c07ce2efc...`) proves **0 dynamic indirect calls and 0 dynamic indirect jumps** across `replace_grant_p2m_mapping`, `get_paged_frame`, `hvm_remove_ioreq_gfn`, and `arch_ioreq_server_disable`.
   - Post-fix:
     - **`#11327-01` (`XSA-543` / `CVE-2026-142564` / `QSB-126`):** `replace_grant_p2m_mapping()` enforces `type == expected_type` (`p2m_grant_map_ro` vs `p2m_grant_map_rw`), rejecting mismatched RO-for-RW unmaps with `GNTST_general_error` (`-1`) so an HVM/PVH grantee no longer retains in the patched model a hidden writable EPT/IOMMU mapping after `PGT_writable_page` drops.
     - **`#11327-09`:** `get_paged_frame()` rejects writable grant acquisition (`!readonly`) of `p2m_ram_ro` (`3`) and `p2m_ioreq_server` (`15`) frames with `GNTST_bad_page` (`-9`) and handles `-EPERM` (`p2m_mmio_direct`) cleanly instead of hitting `ASSERT_UNREACHABLE()`.
     - **`PV-F2` (`pvdrivers-xenbus.patch`):** `GnttabRevokeForeignAccess()` uses `for (Attempt = 0; Attempt < 100; Attempt++)`, failing closed with `STATUS_UNSUCCESSFUL` (`0xC0000001`) instead of leaving `Attempt == 101` (`STATUS_SUCCESS`) when a backend pins `GTF_reading | GTF_writing`, and `GrantTableMapForeignPages()` initializes unmapped slots to `XEN_GNTTAB_INVALID_HANDLE ((ULONG)-1)` so valid Xen handle `0` is never leaked on batch rollback.
     - **`#11325`:** `ioreq_server_get_info()` rejects mapping legacy GFNs into an already-enabled server (`-EBUSY`), while `hvm_remove_ioreq_gfn()` and `hvm_add_ioreq_gfn()` enforce `iorp->p2m_removed`, `mfn_eq`, and `PGC_allocated` under the P2M lock — yielding **`PROBE_MAPPED = 0`** (live EPT in Trace 33; EPT + IOMMU in standalone model) in **both** CPU EPT and shared VT-d/AMD-Vi IOMMU P2M tables.
3. **M12 — Xen Ring -1 `x86_emulate` Branch-vs-Stub Separator, `pv_emulate_sw_interrupt` (`#11327-05`), & VMX `vpid=0` (`37-MEDIUM` / `s1-xen-boot/0002`): ZERO Ring -1 Hypervisor `RIP`, Host-IDT, or Host-`VPID 0000H`-TLB Control Pre-Fix and Post-Fix.**
   - **Complete Branch-vs-Stub Separation (`xen/arch/x86/x86_emulate/`):** Direct source audit of all **16** control-transfer handlers in `x86_emulate.c` (`JMP` short/near/far/indirect, `Jcc` short/near, `LOOP*`/`JRCXZ`, `CALL` near/far/indirect, `RET` near/far, `INT3`/`INT imm8`/`INTO`/`ICEBP`, `IRET`, `SYSCALL`, `SYSRET`, `SYSENTER`, `SYSEXIT`) proves **0 calls** to `get_stub()`, `init_prefixes()`, `init_evex()`, or `invoke_stub()`. Every guest branch is evaluated purely as C integer arithmetic on the shadow data field `struct cpu_user_regs _regs.rip` (or `ctxt->event` for software interrupts). Conversely, Xen's per-CPU Ring -1 instruction stubs (`alloc_stub_page()` mapped `PAGE_HYPERVISOR_RX` + temporary `map_domain_page()` `RW` alias filled with `0xcc` `INT3` traps + `place_endbr64()` + non-branching FPU/SIMD/BMI/TBM data opcode with Xen-rewritten `(%rax)`/`(%rcx)`/`(%rdi)` scratch `ModR/M` + hardcoded `place_ret()` `0xc3` `ret` / `0xe9` `jmp __x86_return_thunk` + `_ASM_EXTABLE` fixup) **never** emit guest branch opcodes or guest memory addresses.
   - **`pv_emulate_sw_interrupt` (`#11327-05`) & Lazy-FPU (`#11327-06` / `s1-0006`):** `elf_cfg_check.py` verifies `0` dynamic indirect calls and `0` dynamic indirect jumps in `pv_emulate_sw_interrupt` (`0xffff82d0402eb430`, 80 insns) and `pv_inject_event` (`0xffff82d0402ed890`, 117 insns). Pre-fix `#11327-05` (`decode.c:1125` `ud2` `BUG()`) and `#11327-06`/`s1-0006` (Ring -1 `#NM` trap on `stmxcsr`/`femms` with `CR0.TS == 1`) are deterministic **Class A1** traps (`PC_CONTROLLED == 0`); post-fix updates **only** guest `regs->rip += len` (`add %rax, 0x80(%rbx)`) and guest virtual trap state, with `0` host `RIP` or host IDT modification.
   - **VMX `vpid=0` (`37-MEDIUM` / `s1-xen-boot/0002`):** `elf_cfg_check.py` verifies `0` dynamic indirect calls and `0` dynamic indirect jumps across `vmx_vmenter_helper` (`0xffff82d0402a3460`), `vmx_invlpg` (`0xffff82d04029f700`), `vmx_cpu_up` (`0xffff82d04029bc70`), `_vmx_cpu_up` (`0xffff82d04029b500`), and `ept_sync_domain` (`0xffff82d0402dc380`). Per Intel SDM Vol. 3C §29.3.2 & §31.3, Ring -1 VMX root operation exclusively uses `VPID = 0000H` under host `CR3` (never EPT), `INVVPID_ALL_CONTEXT` never flushes `VPID 0000H`, and `vmx_vmenter_helper` writes only VMCS `GUEST_RIP` (`0x681e`), never `HOST_RIP` (`0x6c16`). Post-fix `s1-0002` scopes `if (cpu_has_vmx_vpid)` strictly around ASID handling so `__invept()` always flushes guest EPTP TLBs even when `vpid=0`.

---

## 2. Ranked Summary Table Across M6 & M12 Subtests

| Subtest | Mechanism & Advisory / Patch | Compiled Target (`xen-syms` / Kernel TCB) | Dyn Indirect Calls | Pre-Fix Behavior & `PC_CONTROLLED` | Post-Fix (`-DFIX_APPLIED`) | Isolation Verdict |
|---|---|---|---|---|---|---|
| `01` `M6a-USBIP-IOMMU` | **M6a:** `48-MEDIUM` (`p2-linux-618/0001..0003`) + VT-d/AMD-Vi IOMMU | `usbip_pack_cmd_submit`, `masking_bogus_flags`, `stub_recv_cmd_submit`, `amd_iommu_set_root_page_table` @ `0xffff82d04026f220` | `0` | `transfer_dma=0` sandboxed inside `sys-usb` IOMMU P2M + ASan catches `p2/0002` `heap-use-after-free`; **`0` cross-domain/Xen code overwrite (`PC_CONTROLLED=0`)** | `transfer_dma=0x80001000` (fresh IOMMU map), control/isoc SG rejected (`-EINVAL`), `0` ASan/UBSan, **`PC_CONTROLLED=0`** | **Two-Layer Hardware IOMMU + Kernel URB Flag Sanitization Verified on Tested Models & Binaries** |
| `02` `M6b-11327-01-XSA543` | **M6b:** `#11327-01` (**XSA-543 / CVE-2026-142564 / QSB-126**) | `replace_grant_p2m_mapping` @ `0xffff82d0402b18f0` (72 insns) | `0` | Ring -1 `RIP=0`; retains stale EPT+IOMMU `p2m_grant_map_rw` after `PGT_writable_page` drops (`Class D` grantor model `canary=1`) | Mismatched RO/RW unmap rejected (`GNTST_general_error = -1`), `stale_ept_iommu_rw=0`, **`PC_CONTROLLED=0`** | **Stale Grantor RW EPT/IOMMU Retention Eliminated** |
| `03` `M6b-11327-09-GNTTAB-RO` | **M6b:** `#11327-09` (`00f`) | `get_paged_frame` @ `0xffff82d04021f300` (50 insns) | `0` | Writable grant bypass on `p2m_ram_ro`/`p2m_ioreq_server` + deterministic `SIGILL` (`ud2`) on `-EPERM` (`PC_CONTROLLED=0`) | Rejects writable `p2m_ram_ro` (`3`), `p2m_ioreq_server` (`15`), & `-EPERM` with `GNTST_bad_page` (`-9`), **`PC_CONTROLLED=0`** | **Read-Only & `ioreq` Frames Protected Against Grant Write** |
| `04` `M6b-PV-F2-XENBUS` | **M6b:** `PV-F2` (`40-MEDIUM-OPTIN`, `pvdrivers-xenbus.patch`) | `GnttabRevokeForeignAccess` (`src/xenbus/gnttab.c`) & `GrantTableMapForeignPages` (`src/xen/grant_table.c`) | `0` | `Attempt == 101` false `STATUS_SUCCESS` while backend pins RW grant + handle `0` leaked on rollback (`PC_CONTROLLED=0`) | Fails closed (`STATUS_UNSUCCESSFUL = 0xC0000001`), 100th spin succeeds cleanly, handle `0` unmapped, **`PC_CONTROLLED=0`** | **Pinned Grant Slot & Handle-0 Leak Closed** |
| `05` `M6b-11325-IOREQ-EPT-IOMMU` | **M6b:** `#11325` (`00a`) | `hvm_remove_ioreq_gfn` @ `0xffff82d0402bda20` + `arch_ioreq_server_disable` @ `0xffff82d0402bdc40` | `0` | Ring -1 `RIP=0`; stale EPT + shared IOMMU `p2m_ram_rw` on freed `domheap` MFN (ASan `use-after-poison`, `Class D` reallocated model `canary=1`) | Returns `-EBUSY` (`-16`), enforces `p2m_removed` & `PGC_allocated`, **`PROBE_MAPPED=0`** in EPT & IOMMU, **`PC_CONTROLLED=0`** | **Stale EPT & Shared IOMMU P2M UAF Eliminated** |
| `06` `M12-X86-EMUL-STUB` | **M12:** Xen 4.19 `x86_emulate` + `#11327-06` + `s1-0006` | `x86_emulate` @ `0xffff82d040327480`, `alloc_stub_page` @ `0xffff82d040320100`, `place_ret` @ `0xffff82d0402f71e0` | `0` (control-flow path) / `1` (W^X stub invoke) | `16/16` branch families emit **`0` stub bytes** (pure `_regs.rip` data update); W^X `RX` stub executes non-branching `paddd` + `0xc3` `ret`; `#NM` trap `SIGILL` (`PC_CONTROLLED=0`) | `16/16` branch families emit `0` stub bytes, W^X stub `ret` clean, `get_fpu()` clears `CR0.TS`, `canary_hits=0`, **`PC_CONTROLLED=0`** | **Strict Data-`RIP` vs W^X Data-Stub Separation Verified on Tested Models & Binaries** |
| `07` `M12-11327-05-PV-SW-INT` | **M12:** `#11327-05` (`00f`) | `pv_emulate_sw_interrupt` @ `0xffff82d0402eb430` (80 insns) + `pv_inject_event` @ `0xffff82d0402ed890` | `0` | Deterministic `decode.c:1125` `ud2` `BUG()` trap (`SIGILL`, `pc_in_rx_text=1`, `host_idt_untouched=1`, **`PC_CONTROLLED=0`**) | Sets `addr_size=64` & `cpu_policy`, updates **only** guest `regs->rip += 2` (`0x100001002`), non-`0xcd` -> guest `#GP`, **`PC_CONTROLLED=0`** | **Guest-Only `regs->rip` & Virtual Trap Injection Verified on Tested Models & Binaries** |
| `08` `M12-37-MEDIUM-VMX-VPID0` | **M12:** `37-MEDIUM` (`s1-xen-boot/0002`) | `vmx_vmenter_helper` @ `0xffff82d0402a3460`, `vmx_invlpg` @ `0xffff82d04029f700`, `ept_sync_domain` @ `0xffff82d0402dc380` | `0` | `vpid=0` skipped `__invept` (guest EPTP TLB stale), while Ring -1 `VPID 0000H` host TLB & VMCS `HOST_RIP` stay 100% invariant (**`PC_CONTROLLED=0`**) | `__invept` runs unconditionally when `paging_mode_hap`, `guest_ept_tlb_stale=0`, `host_vpid0_tlb_intact=1`, **`PC_CONTROLLED=0`** | **Host `VPID 0000H` Invariance & Guest `INVEPT` Flush Verified on Tested Models & Binaries** |

---

## 3. Primary-Source & Compiled `xen-syms` Disassembly Proofs

### 3.1 M6a & M6b: VT-d / AMD-Vi Per-Domain IOMMU Sandboxing & Grant/`ioreq` Guards (`xen-syms`)

1. **VT-d / AMD-Vi IOMMU Per-Domain Isolation & Xen Hypervisor Exclusion (`xen/drivers/passthrough/`):**
   - **VT-d (`vtd/iommu.c:441-462, 1477`):** `domain_context_mapping_one()` programs the PCI `(bus, devfn)` context entry strictly with `sys-usb`'s `domid` and `pgd_maddr` (`p2m_get_pagetable(p2m_get_hostp2m(d))` when `iommu_use_hap_pt(d)` is active, or `hd->arch.vtd.pgd_maddr` otherwise).
   - **AMD-Vi (`amd/pci_amd_iommu.c:178`):** `amd_iommu_set_root_page_table(dte, page_to_maddr(root_pg), domid, ...)` (`0xffff82d04026f220`, `114` insns, `0` indirect calls) binds `sys-usb`'s DTE strictly to `sys-usb`'s `domid` and `root_pg`.
   - **Xen Hypervisor Range Removal (`x86/iommu.c:488`):** Even during `dom0` setup (`arch_iommu_hwdom_init`), `remove_xen_ranges(map)` removes Xen `.text`/`.rodata`/`.data`/heap from IOMMU mappings; unprivileged PCI domains (`sys-usb`) start from an empty P2M populated solely with `sys-usb`'s own allocated guest RAM MFNs.
2. **Compiled `xen-syms` Verification of `#11327-01` (`XSA-543`) & `#11327-09` (`get_paged_frame`):**
   - `replace_grant_p2m_mapping` (`0xffff82d0402b18f0`, `72` insns, `dyn_indirect_calls=0`):
     ```asm
     ffff82d0402b1904:  f6 c1 04       test   $0x4,%cl           ; flags & GNTMAP_readonly
     ffff82d0402b190a:  41 0f 95 c5    setne  %r13b
     ffff82d0402b1914:  41 83 c5 07    add    $0x7,%r13d         ; expected_type: 8 (ro) vs 7 (rw)
     ...
     ffff82d0402b1985:  41 39 d5       cmp    %edx,%r13d         ; type == expected_type
     ffff82d0402b1988:  75 c1          jne    ffff82d0402b194b   ; -> mov $0xffffffff,%ebp (GNTST_general_error)
     ffff82d0402b1995:  e8 46 3a 02 00 call   <p2m_remove_page>  ; unmaps both EPT & shared IOMMU P2M
     ```
   - `get_paged_frame` (`0xffff82d04021f300`, `50` insns, `dyn_indirect_calls=0`):
     ```asm
     ffff82d04021f337:  83 fa 0e       cmp    $0xe,%edx          ; p2m_is_foreign (14)
     ffff82d04021f33a:  74 46          je     ffff82d04021f382
     ffff82d04021f33c:  40 84 ed       test   %bpl,%bpl          ; if (!readonly)
     ffff82d04021f33f:  75 0a          jne    ffff82d04021f34b
     ffff82d04021f341:  83 fa 03       cmp    $0x3,%edx          ; p2mt == p2m_ram_ro (3)
     ffff82d04021f344:  74 3c          je     ffff82d04021f382   ; -> put_page + GNTST_bad_page (-9)
     ffff82d04021f346:  83 fa 0f       cmp    $0xf,%edx          ; p2mt == p2m_ioreq_server (15)
     ffff82d04021f349:  74 37          je     ffff82d04021f382   ; -> put_page + GNTST_bad_page (-9)
     ```

### 3.2 M12: Xen 4.19 `x86_emulate` Branch-vs-Stub Architecture, `pv_emulate_sw_interrupt`, & VMX `vpid=0`

1. **Why Guest Control-Flow Instructions Do Not Enter a Ring -1 Stub (`xen/arch/x86/x86_emulate/x86_emulate.c`):**
   - `run_test.py` audits all **16** control-flow `case` blocks in `/srv/qubes-lab/tcb/xen-4.19/xen/arch/x86/x86_emulate/x86_emulate.c` (`0x70..0x7f` `Jcc`, `0x9a` `CALL far`, `0xc2/0xc3` `RET`, `0xca/0xcb` `RET far`, `0xcc/0xcd/0xce/0xf1` `INT*`, `0xcf` `IRET`, `0xe0..0xe3` `LOOP*`/`JRCXZ`, `0xe8` `CALL rel`, `0xe9/0xeb` `JMP rel`, `0xea` `JMP far`, `0xff /2..5` `CALL */JMP *`, `0x0f 0x05` `SYSCALL`, `0x0f 0x07` `SYSRET`, `0x0f 0x34` `SYSENTER`, `0x0f 0x35` `SYSEXIT`, `0x0f 0x80..0x8f` `Jcc near`) and confirms **zero occurrences** of `get_stub`, `init_prefixes`, `init_evex`, `invoke_stub`, or `emulate_stub`. Every handler mutates only the local C struct `struct cpu_user_regs _regs` (`_regs.r(ip) = ...`) committed to `*ctxt->regs = _regs` at `complete_insn:` (`x86_emulate.c:8450`).
   - Conversely, every Ring -1 stub page is mapped **Read-Execute only** (`PAGE_HYPERVISOR_RX | MAP_SMALL_PAGES` in `alloc_stub_page()`, `smpboot.c:676`, `0xffff82d040320100`, `0` indirect calls), temporarily written through a non-executable `map_domain_page()` `RW` alias pre-filled with `0xcc` (`INT3`) traps (`get_stub()`, `private.h:679`), restricted to non-branching FPU/MMX/SSE/AVX/BMI/TBM/I/O data opcodes whose memory `ModR/M` is rewritten to Xen stack scratch registers (`(%rax)`, `(%rcx)`, `(%rdi)`), wrapped in `_ASM_EXTABLE(.Lret, .Lfix)` (`private.h:715`), and terminated exclusively by `place_ret()` (`alternative.c:151`, `0xffff82d0402f71e0`, `0` indirect calls):
     ```asm
     ffff82d0402f71e0 <place_ret>:
     ffff82d0402f71e0:  40 f6 c7 20    test   $0x20,%dil         ; ITS cacheline-half check
     ffff82d0402f71e4:  75 52          jne    ffff82d0402f7238
     ...
     ffff82d0402f7223:  89 47 01       mov    %eax,0x1(%rdi)     ; disp32 to __x86_return_thunk
     ffff82d0402f722a:  c6 07 e9       movb   $0xe9,(%rdi)       ; jmp __x86_return_thunk (-> ret)
     ...
     ffff82d0402f7238:  c6 07 c3       movb   $0xc3,(%rdi)       ; hardcoded 0xc3 ret
     ```
2. **`pv_emulate_sw_interrupt` (`#11327-05`, `0xffff82d0402eb430`, `80` insns, `0` indirect calls):**
   ```asm
   ffff82d0402eb520:  81 7c 24 44 cd 00 00 00  cmpl   $0xcd,0x44(%rsp)   ; ctxt.ctxt.opcode == 0xcd (INT $imm8)
   ffff82d0402eb528:  0f 85 78 ff ff ff        jne    <pv_emulate_sw_interrupt+0x76> ; -> #GP
   ffff82d0402eb530:  48 01 83 80 00 00 00     add    %rax,0x80(%rbx)    ; guest regs->rip += len (data only!)
   ffff82d0402eb567:  e8 24 23 00 00           call   <pv_inject_event>  ; guest virtual trap injection
   ```
3. **VMX `vpid=0` & `vpid_sync_*` (`37-MEDIUM` / `s1-xen-boot/0002`, `vmx_vmenter_helper` @ `0xffff82d0402a3460`, `219` insns, `0` indirect calls):**
   ```asm
   ffff82d0402a34c5:  b8 1e 68 00 00           mov    $0x681e,%eax       ; VMCS GUEST_RIP (never HOST_RIP 0x6c16)
   ffff82d0402a34ca:  0f 79 85 80 00 00 00     vmwrite 0x80(%rbp),%rax   ; writes guest regs->rip only
   ```

---

## 4. Reproducible Verification Commands & Verbatim Output Summary

Run in **AWS Lab Mode** (`--require-lab`, verifying GCC 13.3 + Clang 18.1 native & ASan/UBSan/LSan + standalone `.o` CFG + `xen-syms` CFG/disassembly + Xen 4.19/Linux 6.18 TCB sources + 11 verified patches):

```bash
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul/tests/run_test.py --require-lab
```

Run in **Isolated Clean-Clone Standalone Mode** (`sudo -n unshare -m` with empty `tmpfs` hiding `/srv/qubes-lab`):

```bash
CLONE_DIR=$(mktemp -d /tmp/pc_lane17e_clone_XXXXXX)
cp -r /srv/qubes-lab/runs/pc-control-20261209/{common,lane-17-obscure-m6-m12-dma-iommu-xen-emul} "$CLONE_DIR/"
sudo -n unshare -m bash -c "mount -t tmpfs tmpfs /srv/qubes-lab && sudo -n -u ubuntu python3 -B \"$CLONE_DIR/lane-17-obscure-m6-m12-dma-iommu-xen-emul/tests/run_test.py\""
rm -rf "$CLONE_DIR"
```

Verbatim excerpt from `results.log`:

```text
=== Lane 17e (M6 & M12) Obscure PC-Control Suite: PRE-FIX (UNPATCHED) ===
[01:M6a-USBIP-IOMMU] PRE-FIX bus_addr_zero=1 hit_mfn=0x400 (sandboxed in sys-usb) xen_dom0_other_qube_overwrite=0 PC_CONTROLLED=0
[02:M6b-11327-01-XSA543] PRE-FIX mismatch_rc=0 stale_ept_iommu_rw=1 ring_minus1_pc=0 classD_grantor_canary=1
[03:M6b-11327-09-GNTTAB-RO] PRE-FIX ro_write_bypass=1 ioreq_write_bypass=1 mmio_sig=4 pc_in_rx_text=1 PC_CONTROLLED=0
[04:M6b-PV-F2-XENBUS] PRE-FIX attempt101_false_success=1 100th_false_fail=1 handle0_leaked=1 PC_CONTROLLED=0
[05:M6b-11325-IOREQ-EPT-IOMMU] PRE-FIX stale_ept_mapped=1 stale_iommu_mapped=1 ring_minus1_pc=0 classD_reallocated_canary=1
[06:M12-X86-EMUL-STUB-ISOLATION] PRE-FIX branch_families=16/16 stub_bytes_for_branches=0 wx_stub_ret_ok=1 fpu_nm_trap_sig=4 pc_in_rx_text=1 PC_CONTROLLED=0
[07:M12-11327-05-PV-SW-INT] PRE-FIX decode_bug_sig=4 pc_in_rx_text=1 host_idt_untouched=1 PC_CONTROLLED=0
[08:M12-37-MEDIUM-VMX-VPID0] PRE-FIX vpid0_invept_skipped=1 guest_ept_tlb_stale=1 host_vpid0_tlb_intact=1 host_rip_invariant=1 PC_CONTROLLED=0
PRE_FIX_DEFECTS_REPRODUCED=8/8
[gcc_pre_asan_usbip_p2_0002_uaf] exit=1 heap_uaf=True
[gcc_pre_asan_ioreq_11325_uaf] exit=1 use_after_poison=True

=== Lane 17e (M6 & M12) Obscure PC-Control Suite: POST-FIX (-DFIX_APPLIED) ===
[01:M6a-USBIP-IOMMU] POST-FIX transfer_dma=0x80001000 mfn=0x401 ctrl_sg_rejected=1 cross_domain_code_overwrite=0 PC_CONTROLLED=0
[02:M6b-11327-01-XSA543] POST-FIX mismatch_rc=-1 stale_ept_iommu_rw=0 ring_minus1_pc=0 grantor_PC_CONTROLLED=0
[03:M6b-11327-09-GNTTAB-RO] POST-FIX ro_write_rc=-9 ioreq_write_rc=-9 mmio_eperm_rc=-9 PC_CONTROLLED=0
[04:M6b-PV-F2-XENBUS] POST-FIX pinned_status=0xc0000001 recycled=0 100th_ok_status=0x00000000 handle0_leaked=0 PC_CONTROLLED=0
[05:M6b-11325-IOREQ-EPT-IOMMU] POST-FIX pathA_rc=-16 PROBE_MAPPED=0 ept_mapped=0 iommu_mapped=0 PC_CONTROLLED=0
[06:M12-X86-EMUL-STUB-ISOLATION] POST-FIX branch_families=16/16 stub_bytes_for_branches=0 wx_stub_ret_ok=1 fpu_get_fpu_ok=1 canary_hits=0 PC_CONTROLLED=0
[07:M12-11327-05-PV-SW-INT] POST-FIX guest_rip=0x100001002 sw_vec=0x80 non_cd_gp=1 host_idt_untouched=1 PC_CONTROLLED=0
[08:M12-37-MEDIUM-VMX-VPID0] POST-FIX vpid0_invept_executed=1 guest_ept_tlb_stale=0 host_vpid0_tlb_intact=1 host_rip_invariant=1 PC_CONTROLLED=0
VERDICT_POST_FIX=M6_AND_M12_ISOLATION_PROVEN
```
