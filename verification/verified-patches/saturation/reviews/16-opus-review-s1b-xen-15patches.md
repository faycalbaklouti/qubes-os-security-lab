# Hostile maintainer review: lane-s1b Xen patches 0001–0015 on Xen 4.19.6-7 (Qubes R4.3)

- **Reviewer:** `anthropic/claude-opus-5-5`, acting as a skeptical Xen maintainer.
- **Date:** 4 December 2026.
- **Host:** `ssh aws`, which resolves to `<aws-ec2-id>` (`m8i.4xlarge`, Intel Xeon 6975P-C). The instance ID in `/home/user/AGENTS.md` is stale. I did not touch `<aws-ec2-id>`.
- **Working directory:** `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s1b/`
- **Files left alone:** nothing under `tracker/`, `repos/`, or `lane-s1b/` was changed. I queried the shared lab dom0 read-only and did not modify it.
- **Review status:** this is one Opus review. It **is not** the required independent hostile review by `anthropic/claude-fable-5-2` and direct `google/gemini-4-carbon`. That review is still outstanding.

---

## 1. Bottom line, most important first

1. **S1B-01 (patch 0012) is a real bug in the source code, and in a normal Qubes setup with PCI passthrough, a compromised `sys-net-dm` or `sys-usb-dm` can reach it. Neither of the gates you asked about blocks it.**
   - `xsm_domctl()` is never called for `XEN_DOMCTL_bind_pt_irq` or `XEN_DOMCTL_unbind_pt_irq`. `do_domctl()` handles both before that check runs.
   - The stubdomain also passes `irq_access_permitted()`. It legitimately holds the interrupts of the device it emulates.

   **It still does not meet the bar for `advisories/01-in-qubes-threat-model-qsb/`:**
   - Nothing was shown on a live hypervisor.
   - Our lab cannot run this code path. Its Xen says `I/O virtualisation disabled`, and `sys-net` and `sys-usb` have no PCI devices.
   - An attacker would first need code execution inside the QEMU stubdomain, and nobody in this project has shown that.

   **Verdict:** **DOWNGRADE** from "QSB candidate (HIGH)" to "confirmed in source; no security impact demonstrated; waiting for an isolated live test". The code fix itself is a **PASS**.
2. **All 15 patches apply and build.** Each one applies with `git am --whitespace=error` on Xen 4.19.6, plus Qubes `qubes-vmm-xen` `release4.3` @ `9a0e6ec` ("version 4.19.6-7", 80 spec patches including `0510-xsa543`), plus our verified stack (`11325`, `11327-02..09`, `h10-02`, `11327-xenstored`, `S1-01`). Every pre-fix and post-fix build with `-Werror` succeeds with **zero compiler warnings**.
3. **I found no regression in any legitimate path I could run:**
   - 9 PCMPESTRI-family encodings match the real CPU.
   - 16 real, non-empty LZ4 streams decompress byte-identically in both the hypervisor and toolstack decoders.
   - 6 real ELF images parse and load identically.
   - The legitimate QEMU values for 0012 (`device` 0–31, `intx` 0–3) are still accepted.
4. **Some texts must be corrected before publication.** The code does not change.
   - The 0007 commit message says hardware "saturates negative lengths to 0". This is wrong: hardware takes the absolute value.
   - The 0012 message and the findings use the wrong object size: it is a 116-byte object in a 128-byte block, not 120 bytes. The bit operations are non-atomic. The `irq <= 0` hunks are defensive only.
   - The 0014 message overstates what it fixes. The hypervisor's `unlz4()` can still read past its input after the fix (reproduced under ASan).
   - The S1B-03 "self-refutation" in `findings.md` is wrong: AMD hosts use lazy FPU switching by default.
5. **Two findings are more serious than the lane says, but both stay non-QSB:**
   - **0002 (S1B-04):** with `vpid=0`, or on a CPU without VPID, Xen *never* runs `INVEPT` after changing a guest's memory map.
   - **0006 (S1B-03):** on old AMD CPUs that support 3DNow!, unpatched FEMMS emulation can fault *inside Xen*, and that fault is fatal. On all current CPUs, this code cannot be reached.
6. **Nobody has run the stock `test_x86_emulator` suite to completion for this lane.** On this host it stops at the same unrelated EVEX test before and after the patches, with 153 tests passed in both runs. The lane's explanation for that failure is not supported by my checks. I tested the changed opcodes with a separate harness that compares the emulator against the real CPU (§4.2).

---

## 2. Per-patch verdicts

**Evidence key:**
- **S** = source review in the real 4.19.6-7 tree
- **B** = `-Werror` builds before and after the patch
- **T** = a test I wrote and ran independently; the lane's own `t01..t15` logs were **not** re-run
- **H** = compared against native hardware

| Patch | Lane ID | What it fixes | Verdict | Evidence | Notes |
|---|---|---|---|---|---|
| 0012 | S1B-01 | `bind/unbind_pt_irq` bounds on `u.pci.device` and `u.pci.intx` | **Code PASS. Classification DOWNGRADE. Commit message needs fixing.** | S, B | See §3. The bug is reachable from `*-dm` in source, but it does not meet the QSB bar. The `irq <= 0` hunks and the `machine_gsi >= nr_pirqs` check have no effect in practice, because no domain is ever granted IRQ 0. Legitimate QEMU values still pass. Applies cleanly on `stable-4.19`, including its XSA-509 `is_dying` hunk. |
| 0001 | S1B-02 | AMD-Vi MSI interrupt-remapping entry allocation for IVRS-aliased devices | **PASS** | S, B | Inside `update_intremap_entry_from_msi_msg()`, the lock, the table write and the free all use `req_id`. Only the allocation uses the raw `bdf`, whose `intremap_inuse` bitmap stays NULL when the device appears only in an alias entry: `add_ivrs_mapping_entry()` allocates the table and sets `valid` only on `alias_id`. Hardware-specific and not shown on real hardware. Nit: the HPET hunk does nothing on real firmware (HPET special entries alias to themselves), and the nested `{ unsigned int req_id ... }` block is not Xen style. Needs a rebase for `staging`. |
| 0002 | S1B-04 | VMX skips `INVEPT` when VPID is off | **PASS. Upgrade the description.** | S, B | `ept_sync_domain_mask()` only sends IPIs. Its own comment reads "Invalidation will be done in vmx_vmenter_helper()". The only `INVEPT` after boot sits after `if ( !cpu_has_vmx_vpid ) goto out;`, and has done since `8eb2235599` (2015); `staging` is still unfixed. With `vpid=0` on the boot line, or under a hypervisor that hides VPID, stale guest-physical TLB entries are therefore **never** flushed. Not the default Qubes configuration: the lab Xen reports VPID. Still non-QSB. |
| 0006 | S1B-03 | FEMMS skips `get_fpu()` and the stub | **PASS. Correct the findings text.** | S, B, T | Before: the emulator ran raw `femms` with `get_fpu == NULL`, with guest `CR0.TS=1`, and with `CR0.EM=1`. After: it returns UNHANDLEABLE, `#NM` and `#UD` respectively. The lane says eager FPU leaves `CR0.TS` clear; that is wrong for AMD, where `should_use_eager_fpu()` is false. On a 3DNow! host, raw `femms` with `TS=1` therefore raises `#NM` inside Xen, which is fatal (`do_device_not_available()` → `fatal_trap()`). Not shown live. Reachable only on AMD family 10h/12h-era hosts. Intel and AMD family 15h+ CPUs have no 3DNow!, so the emulator returns `#UD` first. Needs a rebase for `staging`. |
| 0007 | S1B-09 | 32-bit VPCMPESTRI/M leaks `VEX.W` into the stub | **PASS. Fix the commit message.** | S, B, T, H | Before the patch, 1 of 9 encodings differed from the CPU: 32-bit `VEX.W=1` gave `EFLAGS.SF` = 0 where the CPU gives 1. After the patch, 0 of 9 differ. The CPU ignores `VEX.W` in compatibility mode and uses \|EAX\| (EAX = -3 gives length 3). It does *not* "saturate to 0". Wrong result in emulation only; no security impact. |
| 0003 | S1B-05 | VT-d fault-record wrap off by one; incomplete clear | **PASS** | S, B | `cap_num_fault_regs()` already adds 1, so `> N` was wrong and `>= N` is right. The clear loop needs `* PRIMARY_FAULT_REG_LEN`. `iommu_alloc()` permits `FRO + N*16 == PAGE_SIZE`, so the read past the end is possible. Hardware-specific. |
| 0013 | S1B-08 | Starting fault index, ME quirk NULL, AMD `event_str[-1]` | **PASS** | S, B | All three are defensive. Hardware or firmware would have to be faulty. The new `-ENODEV` is passed back correctly by `me_wifi_quirk()`. |
| 0004 | S1B-06 | `for_each_rmrr_device()` reads one element past the end | **PASS** | S, B | Same semantics, with the bounds check moved first. The extra read stays inside the heap; no impact. |
| 0005 | S1B-07 | Out-of-memory paths | **PASS (hygiene)** | S, B | `XFREE` prevents a dangling pointer after an allocation failure at boot. The `page_to_mfn(NULL)` change only removes undefined behaviour: on failure, the VT-d and AMD quarantine teardown both reset the root (`pgd_maddr = 0` or `root_table = NULL`), so the garbage `leaf_mfn` was never used. |
| 0008 | S1B-10 | SVM OSVW shift by 64 | **PASS** | S, B | Correct. Real AMD CPUs report short OSVW lengths. |
| 0010 | S1B-13 | Toolstack LZ4 and the shared decoder | **PASS** | S, B, T | The 16 non-empty valid streams are byte-identical before and after, in both decoders. Before the patch, the toolstack decoder returned an uninitialised tail when the size trailer was too large (`rc=0`, wrong output) and accepted match offset 0. After the patch it rejects both. Before the patch, UBSan reported misaligned `U64_S` access on 12 of the 18 vectors (58 report lines); after it, there are none. The clang `-Werror` hypervisor build is fine with the packed structs. Needs a rebase for `staging`. |
| 0014 | S1B-12 | libelf and `unlz4` | **PASS, no regression. DOWNGRADE the claim.** | S, B, T | Valid streams and ELF images are unchanged. **After the fix, the Xen-path `unlz4()` still reads past its input** when the size trailer overstates the output (ASan `unknown-crash` at `lz4/decompress.c:90`, the same as before). `elf_is_elfbinary()` still reads a misaligned `Elf32_Ehdr`. The `fill()` changes are dead code in Xen, whose only caller passes a buffer. The empty-stream case used to read past the 8-byte input and is now rejected. Inputs are boot-loaded dom0 kernels, so there is no security impact. |
| 0009 | S1B-11 | libelf `xdest_base` cleared on error | **PASS (hygiene, no impact)** | S, B, T | In toolstack builds `elf_load_image()` always returns 0, so the 5 error paths cannot trigger. Only Xen's PVH dom0 loader can reach them. Real ELF loads are identical before and after, with `xdest_base` NULL. |
| 0011 | S1B-14 | `xc_inflate_buffer()`, `page_shift`, `p2m_pfns` initialisation | **PASS** | S, B | The 18-byte minimum equals the smallest possible gzip file. Before the patch, `old_end_frame` was never 0, so `p2m_pfns[0..1]` were never initialised. Not tested at runtime by me. |
| 0015 | S1B-15 | PV restore NULL dereference; module count | **PASS** | S, B | Valid streams send `X86_PV_P2M_FRAMES` before `PAGE_DATA`. libxl's legitimate paths load at most 2 modules (`XG_MAX_MODULES`). The new check uses `XC_OUT_OF_MEMORY`; `XC_INVALID_PARAM` would fit better (nit). Not tested at runtime by me. |

**Upstream applicability**, checked with `git apply --cached` applied in sequence:
- On `stable-4.19` @ `e1ceabe19e`: all 15 apply cleanly.
- On `staging` @ `7865b576a7` (4 Dec 2026):
  - 0001, 0006 and 0010 need a rebase. For example, `staging` now uses `vcpu_must_have()` and `hpet_sbdf.sbdf.bdf`.
  - 0002, 0007 and 0012 apply only with reduced context (`-C1`).
  - The rest apply cleanly.
- Since the lane's base (`fce6e50027`), the only `staging` commit touching these files is `8de9fb6f90` (`cpu_has_amd_erratum` cleanup). It does not fix any of these bugs.

---

## 3. S1B-01 / 0012: line-by-line trace

Line numbers refer to the **pre-fix** tree (tag `verified-stack` in `tree/xen-pre`). In Xen 4.19, `pt_irq_create_bind()` lives in `xen/drivers/passthrough/x86/hvm.c`; the old `io.c` was renamed. The Qubes hypervisor config (`qubes-vmm-xen-r43-latest/config`) has `# CONFIG_DEBUG is not set` and `# CONFIG_XSM is not set`.

1. **`do_domctl()`** in `xen/common/domctl.c`. Line 558 sends `XEN_DOMCTL_bind_pt_irq` and `XEN_DOMCTL_unbind_pt_irq` straight to `arch_do_domctl()` and then jumps to `domctl_out_unlock_domonly`, all inside the switch that runs without the domctl lock. **`xsm_domctl(XSM_OTHER, ...)` at line 568 is never reached.** The dummy `xsm_domctl()` even lists both commands under `ASSERT_UNREACHABLE()`.
2. **`xsm_bind_pt_irq()` and `xsm_unbind_pt_irq()`** in `xen/include/xsm/dummy.h`, lines 475–487, check `XSM_DM_PRIV`. In `xsm_default_action()`, `XSM_DM_PRIV` succeeds when `current->domain->target == d`. libxl sets that relationship for the device-model stubdomain in `libxl_dm.c:2441` with `xc_domain_set_target(ctx->xch, dm_domid, guest_domid)`. **`sys-net-dm` therefore passes for `sys-net`, and `sys-usb-dm` for `sys-usb`.**
3. **`arch_do_domctl()`** in `xen/arch/x86/domctl.c`:
   - Line 542 is the XSM check.
   - Line 547 sets `irq <= 0 → -EPERM` but has no `break`.
   - Line 552 checks `irq_access_permitted(currd, irq)`. Here `irq = domain_pirq_to_irq(target, machine_irq)` and `currd` is the **stubdomain**.
   - Line 557 calls `pt_irq_create_bind()`, but only if `is_iommu_enabled(d)`.
4. **Who holds the interrupt permission.** It is the stubdomain itself:
   - **Legacy INTx (GSI):** Qubes patch 0607 adds the guest's PCI devices to the stubdomain (`libxl_dm.c:2494` calls `libxl__add_pcis(egc, ao, dm_domid, ...)`). That path ends in `pci_add_dm_done()` running with `domid = stubdomain`, which calls `xc_physdev_map_pirq(ctx->xch, domid, irq, &irq)` (`libxl_pci.c:1493`) and `xc_domain_irq_permission(ctx->xch, domid, irq, 1)` (`libxl_pci.c:1501`).
   - **MSI and MSI-X:** when QEMU in the stubdomain maps an MSI interrupt, `allocate_and_map_msi_pirq()` calls `create_irq(NUMA_NO_NODE, true)`, which grants the new IRQ to `current->domain` (`xen/arch/x86/irq.c:301`). `map_domain_pirq()` then requires `irq_access_permitted(current->domain, irq)` (`irq.c:2176`), and the stubdomain passes.
   - **No domain is granted IRQ 0** (dom0 gets `1..nr_irqs_gsi-1`; libxl grants only `0 < irq < 0xff`). So the missing `break` at line 547 always ends in `-EPERM` anyway, which makes that part of 0012 cosmetic.
5. **`pt_irq_create_bind()`** in `xen/drivers/passthrough/x86/hvm.c:220`. The `PT_IRQ_TYPE_PCI` and `PT_IRQ_TYPE_MSI_TRANSLATE` paths copy `u.pci.device` (0–255) and `u.pci.intx` (0–255) into `digl` and `girq` (line 442) with no range check. `hvm_pci_intx_gsi()` and `hvm_pci_intx_link()` mask their results, so the `girq[]` and `link_cnt[]` indexes stay in bounds. The raw values, however, are stored for later use.
6. **The out-of-range bit write.**
   - **Set:** when the physical interrupt fires, `hvm_dirq_assist()` (`hvm.c:864`) calls `hvm_pci_intx_assert(d, digl->device, digl->intx)`. That reaches `__hvm_pci_intx_assert()` (`xen/arch/x86/hvm/irq.c:96-98`), where `ASSERT((device <= 31) && (intx <= 3))` is compiled out when `CONFIG_DEBUG=n`, followed by `__test_and_set_bit(device*4 + intx, &hvm_irq->pci_intx.i)`. The bit number can be anything from 0 to 1275.
   - **Clear:** when the guest acknowledges the interrupt (EOI), the path `vioapic_update_EOI()` (`vioapic.c:548`) → `hvm_dpci_eoi()` → `__hvm_dpci_eoi()` (`hvm.c:918`) → `__test_and_clear_bit(...)` (`irq.c:133`) clears the bit.
7. **What gets overwritten.** I checked this with `pahole` on this lane's `xen-syms`:
   - `pci_intx` is at 0–15, `isa_irq` at 16–23, `pci_link.route[]` at 24–31, `dpci` at **56–63** and `nr_gsis` at **64–67**.
   - `gsi_assert_count[]` starts at 68.
   - A domU allocates `offsetof(gsi_assert_count[48])` = **116 bytes** (`xen/arch/x86/hvm/hvm.c:626`). Xen's allocator rounds that up to a **128-byte block** (`MEM_ALIGN` is 16).
   - Bit offsets 0–1275 reach bytes 0–159. That covers the `dpci` pointer, `nr_gsis`, the allocator **header of the next block** (`prev_hdr` and the `size`/flags word, bytes 128–143), and **the first 16 bytes of the next block** (bytes 144–159; free-list pointers if that block is free).
   - The lane's "40 bytes past a 120-byte allocation" should be replaced with these figures.

**Answer to (a).** Yes, in source code. A Qubes stubdomain passes both checks that actually exist on this path: `xsm_bind_pt_irq(XSM_DM_PRIV)` and `irq_access_permitted(currd, irq)`. `xsm_domctl()` is not on the path. The extra condition `is_iommu_enabled(d)` holds on any real machine where `sys-net` or `sys-usb` has PCI devices.

**Answer to (b).** In source, the bug is reachable from `sys-net-dm` and `sys-usb-dm`, and the two gates do not block it. It is **not** eligible for `01-in-qubes-threat-model-qsb`:
- It was not shown live.
- The shared lab cannot exercise it. `logs/live-lab-readonly.log` shows `(XEN) I/O virtualisation disabled`, and `xl pci-list` is empty for both `sys-net` and `sys-usb`. The KVM command line has no `intel-iommu` device, so `bind_pt_irq` would return `-ESRCH`.
- It needs a separate, undemonstrated compromise of QEMU in the stubdomain.

Suggested wording: "Hypervisor memory-safety bug confirmed in source code. A compromised device-model stubdomain can reach it. No security impact demonstrated." Do **not** contact the Qubes security team on this basis.

**Further observations (source only, not tested, not part of 0012):**
1. Bits can be **cleared without any device interrupt**. `vioapic_update_EOI()` calls `hvm_dpci_eoi()` for every pin whose vector matches the one the guest acknowledges.
2. Every `bind_pt_irq` call on an already-mapped interrupt adds another `digl`/`girq` pair. There is no duplicate check and no limit, so a compromised stubdomain could probably exhaust Xen's heap.
3. `struct hvm_girq_dpci_mapping.machine_gsi` is `uint8_t`, but pirq numbers can be larger than 255. This is pre-existing.

All three are worth raising upstream, but **none was demonstrated**.

**What a QSB-level claim would need:**
- A throwaway bare-metal Intel machine (or a nested setup with a virtual IOMMU and interrupt remapping) running Qubes 4.19.6-7 from the `latest` and `security-testing` repositories, with a test HVM qube that has a passed-through device and a stubdomain.
- From that stubdomain, issue `XEN_DOMCTL_bind_pt_irq` with `device=32` (bit 128 lands harmlessly in `isa_irq`).
- Make the device fire an interrupt, then compare the `ISA_IRQ` HVM save record (for example with `xen-hvmctx`) before and after the fix.

Never do this on the shared dom0.

---

## 4. Regression evidence I produced

All paths below are relative to `verify-opus-s1b/`.

### 4.1 Tree, apply and builds
- **`setup-tree.sh` and `logs-setup-tree.log`.** The Xen 4.19.6 tarball (sha256 `c95ead2c...`) matches the signed tag `RELEASE-4.19.6`: `git verify-tag` reports a good signature from key `23E3222C145F4475FA8060A783FE14C957E82BD9`, and apart from bundled subprojects the only differences are `.gitarchive-info` and `tools/fuzz/libelf/libelf-fuzzer.c` (present in the tarball but skipped by `git add` because `.gitignore` matches it), neither relevant here. The 80 Qubes 4.19.6-7 patches apply with `patch -F0`. The 12 stack patches match their `SHA256SUMS` and apply with `git am --whitespace=error`. `11327-01` was left out because XSA-543 in 4.19.6-7 replaces it. Then 0001..0015 apply with `git am --whitespace=error`.
- **`build-all.sh`, `logs/build-all.out` and `logs/hv-*.log`.** These are `-Werror` builds before and after the patches. The only warnings are identical linker "orphan `.note.GNU-stack`" notes and my own Kconfig override message.

  | Build | Result | `xen.gz` / library sha256 |
  |---|---|---|
  | Hypervisor, Qubes config, GCC 13.3 | pre OK | `e3a85407...` |
  | Hypervisor, Qubes config, GCC 13.3 | post OK | `970b9146...` |
  | Hypervisor, `CONFIG_DEBUG=y` | pre OK | `6460a911...` |
  | Hypervisor, `CONFIG_DEBUG=y` | post OK | `fe385a48...` |
  | Hypervisor, clang 18.1.3 (`build-clang.sh`) | pre OK | `d5bf8b87...` |
  | Hypervisor, clang 18.1.3 (`build-clang.sh`) | post OK | `0595728a...` |
  | `tools/libs` (libxenguest) | pre OK | `85e75460...` |
  | `tools/libs` (libxenguest) | post OK | `13eec9a0...` |
  | x86 emulator harness | pre OK, post OK | — |

  The post-fix `libxenguest.so` hash is bit-identical to the lane's recorded hash, so that build is reproducible.

### 4.2 x86 emulator (0006, 0007)
- **`tests/emul/emul_check.c`, `native.c` and `emul_check.log`.** These link the real `x86_emulate` objects from each tree. The emulator's results are compared with native execution on the same CPU: 64-bit mode directly, and 32-bit compatibility mode through a far call into the `0x23` segment.
  - Before the patches there are **4 differences**: one VPCMPESTRI mismatch and three FEMMS cases that run raw `femms`.
  - After the patches there are **0 differences**.
  - A rerun gave the same result (`emul_check-rerun-*.log`).
- **`probes/vpcmpestri_w.c` and `vpcmpestri_w.log`** record the CPU behaviour itself: in compatibility mode, `VEX.W=1` behaves exactly like `W=0` (absolute value, `SF=1`), while the 64-bit stub form gives `SF=0`.
- **The stock suite** (`logs/x86emu-run*.log`):
  - Before and after the patches, it stops at `{evex} vmovq %xmm11,32(%ecx)` with **153 tests passed in both runs**.
  - Building with `-ffixed-xmm8..15`, building with `-Og` (the `staging` setting), and using glibc tunables did not get past that test. Clang could not build the harness.
  - In 32-bit mode that encoding (`62 f1 fd 08 7e 49 04`) is `vmovd %xmm1,0x10(%ecx)`, so the test depends on register state surviving C code. This is a harness or toolchain problem on this host, not a patch regression.
  - The lane's explanation ("32-bit fxsave without rex64") does not fit: this host uses `xsave`, and reserving `xmm8`–`xmm15` changed nothing.

### 4.3 LZ4 (0010, 0014)
The test files are in `tests/lz4/`. The vectors were produced with lz4 1.9.4 in legacy mode (`-1` and `-12 --favor-decSpeed`) with a 4-byte size appended, as the Linux kernel does. They range from 0 bytes to 22 MB and include multi-chunk, incompressible, all-zero, exactly-8 MiB and real `xen-syms` input. Both harnesses were built with ASan and UBSan.
- **Hypervisor path** (`unlz4-xen-path.log`): the real `unlz4.c` and `lz4/decompress.c` on the Xen code path (known output size, no efficient unaligned access).
  - Before and after the patches, all 16 non-empty valid streams give **identical output**.
  - The empty stream read past the end of its buffer before the patch (`heap-buffer-overflow`) and is cleanly rejected after it.
- **Toolstack path** (`xclz4-tools-path*.log`): the real `xg_dom_decompress_lz4.c`, with stubs for the three `xc_dom_*` symbols it uses.
  - Before and after the patches, outputs are **identical**. The empty stream is rejected in both.
  - Before the patch, UBSan reported misaligned `U64_S` access on 12 vectors (58 report lines); after it, there are none.
- **Malformed input** (`bad-vectors*.log`), before → after:
  - Match offset 0: accepted with wrong output → rejected.
  - Size trailer too large, toolstack path: `rc=0` with an uninitialised tail → "decompressed size mismatch".
  - Truncated stream, hypervisor path: ASan read past the end → "data corrupted".
  - Offset 1 (a legitimate run-length copy): identical in both.
- **Remaining gap after the fix** (`bad-vectors-v3.log`): `xen-syms` with its size trailer increased still reads past the end of the input on the Xen path, both before and after (`lz4/decompress.c:90`).

### 4.4 libelf (0009, 0014)
- **`tests/libelf/elfcheck.c` and `elfcheck-*.out`/`.err`.** These use the real libelf sources (toolstack build) on 6 real images: 32-bit and 64-bit, with and without a symbol table, a PIE binary, the multiboot `xen` image and the 22 MB `xen-syms`. Each image is tested both aligned and at an odd address.
  - Header digests, load digests and `xdest_base` are **identical before and after** the patches.
  - UBSan reports drop from 4 to 1. The one left is `elf_is_elfbinary()`.

### 4.5 Live lab (read-only)
- **`logs/live-lab-readonly.log`.** Dom0 runs `xen-hypervisor-4.19.6-6.fc41`, which is **one release behind 4.19.6-7**. I did not update it, because the lab is shared, so the package freshness required for any live claim is **not met**.
  - `(XEN) I/O virtualisation disabled`
  - VPID and EPT are present.
  - `sys-net`, `sys-net-dm`, `sys-usb` and `sys-usb-dm` are running.
  - No PCI devices are assigned.

---

## 5. Suggested text fixes (commit messages only)

The corrected patch files are in `suggested/`. Re-applying the series with these three replacements gives a tree identical to `s1b-all` (`git diff --quiet` returned 0). The full diffs are in `suggested/000{7,12,14}-commit-message.diff`. Summary:

```diff
--- 0007 (commit message)
-positive 64-bit lengths instead of saturating them to 0 as real hardware
-does in 32-bit/compatibility mode.
+positive 64-bit lengths (saturated to 16).  Real hardware ignores VEX.W
+outside 64-bit mode and uses the absolute value of the signed 32-bit
+length (EAX = -3 gives length 3), so the emulated result differs from
+hardware (for example EFLAGS.SF is 0 instead of 1).
--- 0012 (commit message)
-compiles out, allowing atomic bit-set and bit-clear at bit offsets
-0..1275 (bytes 0..159) from hvm_irq->pci_intx.i (16 bytes), corrupting
-hvm_irq->dpci, hvm_irq->nr_gsis, gsi_assert_count[], and up to 40 bytes
-past the 120-byte struct hvm_irq Xen heap allocation.
+compiles out, allowing (non-atomic) bit set and bit clear at bit
+offsets 0..1275 (bytes 0..159) from hvm_irq->pci_intx.i (16 bytes).  For
+a domU, struct hvm_irq is a 116-byte object (offsetof(gsi_assert_count[48]))
+in a 128-byte xmalloc block, so this reaches hvm_irq->dpci,
+hvm_irq->nr_gsis, gsi_assert_count[], the header of the following xmalloc
+block and the first 16 bytes of that block.
 ...
+The last two changes are defensive only: no domain is normally granted
+IRQ 0, so the previous fall-through already ended in -EPERM.
--- 0014 (commit message)
-and reading the trailing uncompressed length, check remaining input size
-before reading chunk headers and payloads, and handle fill()-based
-streaming without advancing inp past inp_start.
+and reading the trailing uncompressed length, check the remaining input
+size before reading a chunk header and against the declared chunk size,
+and handle fill()-based streaming without advancing inp past inp_start.
+This does not bound reads inside lz4_decompress(): on the Xen path the
+decoder is driven by the output size, so a trailing size field that
+overstates the decompressed size can still make it read past the input.
+elf_is_elfbinary() still reads a possibly misaligned Elf32_Ehdr.
```

**Corrections needed in `lane-s1b/findings.md`** (I did not edit it):
- **S1B-01:** classify it as "pending live verification, no security impact demonstrated", not "QSB candidate (HIGH)". Replace the sizes with 116/128 bytes, as in §3.
- **S1B-03:** remove "eager guest FPU loading clears hardware CR0.TS". AMD defaults to lazy FPU switching, so this note is wrong.
- **S1B-04:** add that, with VPID off, `INVEPT` never runs after p2m changes.
- **S1B-09:** replace "saturating to 0" with "absolute value".
- **S1B-12:** say the bounds checks are partial, as in §2.

**Optional follow-up code** (not written or tested here): make the Xen path in `unlz4()` use the input-bounded decoder (`lz4_uncompress_unknownoutputsize()`, which today is compiled only for the toolstack) and check the produced length. That would close the remaining read past the end. It is low priority, because the input is a dom0 kernel supplied by the bootloader.
