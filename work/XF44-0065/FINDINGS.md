## LEAD X44-0065-01 | xen/arch/x86/i387.c:50 | fpu_fxrstor #GP fixup zeroes fpu_ctxt and retries without rerunning AMD cpu_bug_fpu_ptrs clear (XSA-52/XSA-172 bypass)

### Path from attacker to the line
1. **State setup path (PV guest hypercall `HYPERVISOR_vcpu_op` with `VCPUOP_initialise`):**
   - `do_vcpu_op()` (`xen/arch/x86/domain.c:1672` -> `1754`)
   - `common_vcpu_op()` (`xen/common/domain.c:2151` -> `2159-2163`)
   - `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1625` -> `1642`, for non-HVM/PV vCPU)
   - `default_initialise_vcpu()` (`xen/common/domain.c:1991` -> `2000` `copy_from_guest`, `2007` `arch_set_info_guest`)
   - `arch_set_info_guest()` (`xen/arch/x86/domain.c:1122` -> `1249-1250`, when `VGCF_i387_valid` is set)
   - `vcpu_setup_fpu()` (`xen/arch/x86/i387.c:228` -> `232-235`), which copies the 512-byte guest `fpu_ctxt` verbatim into `v->arch.xsave_area->fpu_sse` without validating `mxcsr`.
2. **Trigger path (first context switch onto the initialised vCPU after `VCPUOP_up`):**
   - `__context_switch()` (`xen/arch/x86/domain.c:2097` -> `2136`)
   - `vcpu_restore_fpu()` (`xen/arch/x86/i387.c:175` -> `182`, when `!cpu_has_xsave`)
   - `fpu_fxrstor()` (`xen/arch/x86/i387.c:39` -> `50-55`, `62-104`)

### What the attacker controls and what goes wrong
In `vcpu_setup_fpu()`, the guest supplies an arbitrary 512-byte `fpu_ctxt` blob in `struct vcpu_guest_context`, including `fsw` (offset 2), `fcw` (offset 0), `mxcsr` (offset 24), and byte 511 (`FPU_WORD_SIZE_OFFSET`).

In `fpu_fxrstor()` (`xen/arch/x86/i387.c:39-105`), the AMD `X86_BUG_FPU_PTRS` workaround (introduced for XSA-52 / CVE-2013-2076 and amended for XSA-172 / CVE-2016-3159) runs once **before** the `fxrstorq`/`fxrstor` instruction:

```c
    if ( cpu_bug_fpu_ptrs &&
         !(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f) )
        asm volatile ( "fnclex\n\t"
                       "ffree %%st(7)\n\t" /* clear stack tag */
                       "fildl %0"          /* load to clear state */
                       : : "m" (*fpu_ctxt) );

    /*
     * FXRSTOR can fault if passed a corrupted data block. We handle this
     * possibility, which may occur if the block was passed to us by control
     * tools or through VCPUOP_initialise, by silently clearing the block.
     */
    switch ( __builtin_expect(fpu_ctxt->x[FPU_WORD_SIZE_OFFSET], 8) )
    {
    default:
        asm_inline volatile (
            "1: fxrstorq %0\n"
            ".section .fixup,\"ax\"   \n"
            "2: push %%"__OP"ax       \n"
            "   push %%"__OP"cx       \n"
            "   push %%"__OP"di       \n"
            "   lea  %0,%%"__OP"di    \n"
            "   mov  %1,%%ecx         \n"
            "   xor  %%eax,%%eax      \n"
            "   rep ; stosl           \n"
            "   pop  %%"__OP"di       \n"
            "   pop  %%"__OP"cx       \n"
            "   pop  %%"__OP"ax       \n"
            "   jmp  1b               \n"
            ".previous                \n"
            _ASM_EXTABLE(1b, 2b)
            :
            : "m" (*fpu_ctxt), "i" (sizeof(*fpu_ctxt) / 4) );
        break;
    case 4: case 2:
        asm_inline volatile (
            "1: fxrstor %0         \n"
            ".section .fixup,\"ax\"\n"
            "2: push %%"__OP"ax    \n"
            ...
            "   rep ; stosl        \n"
            ...
            "   jmp  1b            \n"
```

When a guest supplies an `fpu_ctxt` with both an unmasked x87 exception (`fsw & ~fcw & 0x003f != 0`, for example `fsw = 0x0001`, `fcw = 0x0000`) and any reserved bit set in `mxcsr` (`mxcsr & ~mxcsr_mask != 0`, for example `mxcsr = 0xffffffff`):
1. **Shown:** At `i387.c:50-51`, `!(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f)` evaluates to `false`, so the `fnclex; ffree %st(7); fildl` clearing sequence is skipped.
2. **Shown:** At `i387.c:66` (or `i387.c:86`), `fxrstorq`/`fxrstor` raises `#GP` because `mxcsr` contains reserved bits, without updating the x87 FIP/FDP/FOP hardware registers.
3. **Shown:** `_ASM_EXTABLE(1b, 2b)` transfers control to `.fixup` label `2:`, which zeroes all 512 bytes of `*fpu_ctxt` (`rep ; stosl`, setting `fpu_ctxt->fsw = 0`, `fpu_ctxt->fcw = 0`, `fpu_ctxt->mxcsr = 0`) and jumps directly back to `1b` (`fxrstorq`/`fxrstor`), bypassing the `cpu_bug_fpu_ptrs` clearing check at `i387.c:50-55`.
4. **Inferred (from AMD pre-Fam17h `X86_BUG_FPU_PTRS` hardware behavior documented in `xen/arch/x86/cpu/amd.c:1106-1111` and XSA-52/XSA-172):** The retried `fxrstorq`/`fxrstor` runs on the zeroed `fpu_ctxt` where `fsw == 0` (no unmasked x87 exception pending), so hardware does not overwrite FIP/FDP/FOP. The guest therefore enters execution with the previous vCPU's (another domain's or dom0's) x87 instruction pointer (`FIP`), data pointer (`FDP`), and last opcode (`FOP`) intact in hardware registers, which can be read via `FNSTENV`/`FNSAVE`.

### Preconditions under Qubes defaults and unknowns
- **Host CPU:** Must be an AMD processor lacking `X86_FEATURE_RSTR_FP_ERR_PTRS` (pre-Fam17h AMD, setting `X86_BUG_FPU_PTRS` at `xen/arch/x86/cpu/amd.c:1110-1111`) **and** running with `!cpu_has_xsave` (either pre-Bulldozer AMD such as Fam10h/12h/14h which lacks hardware XSAVE, or Xen booted with `xsave=0`).
- **Domain type & vCPU count:** Reaching `vcpu_setup_fpu()` from an untrusted guest requires a **PV** domain (`arch_initialise_vcpu` routes HVM/PVH to `arch_set_info_hvm_guest`, `xen/arch/x86/domain.c:1629-1642`) with at least one uninitialised vCPU (`!v->is_initialised` at `xen/common/domain.c:2007`, so `max_vcpus >= 2` since vCPU 0 is already initialised by the toolstack). Under Qubes defaults, AppVMs are PVH and PV64 stub domains are created with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`).
- **XSM:** Off by default (`# CONFIG_XSM is not set` in `xen/.config`); `VCPUOP_initialise` is available to any PV domain for its own uninitialised vCPUs with no XSM restriction.
- **Not established from source alone:** Whether any non-default Qubes configuration creates multi-vCPU PV domains (e.g., user-configured `virt_mode=pv` qubes with `vcpus >= 2`), and whether on AMD Fam15h/16h hardware with `cpu_has_xsave` enabled, the sibling `xrstor()` path (`xen/arch/x86/xstate.c:396-499`) also preserves FIP/FDP/FOP after Stage 1 clears `xstate_bv` to `0`.

### Decisive observation for a lab test
On an AMD host with `X86_BUG_FPU_PTRS` active and `!cpu_has_xsave` (or `xsave=0`), run a victim vCPU on a pinned pCPU that executes an x87 floating-point instruction with a distinctive known `FIP`/`FDP`/`FOP`, then schedule onto that same pCPU a secondary PV vCPU initialised via `VCPUOP_initialise` (`VGCF_i387_valid`) with `fsw = 0x0001`, `fcw = 0x0000`, and `mxcsr = 0xffffffff`. On first entry, the secondary vCPU inspects its x87 environment via `FNSTENV`:
- **Defect present:** `FIP`, `FDP`, and `FOP` match the victim vCPU's values (and `FCW`/`FSW`/`MXCSR` are 0 from the `.fixup` zeroing).
- **Fixed:** `FIP`, `FDP`, and `FOP` reflect the Xen-scrubbed dummy values (pointing to the FPU save area from `fildl`) or zero rather than the victim vCPU's pointers.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`, Xen 4.23-unstable):** `git log -n 3 -L 39,105:xen/arch/x86/i387.c` shows the last change to `fpu_fxrstor` was `729953c4f3` ("x86: Use asm_inline for ALTERNATIVE() and EXTABLE"). `HEAD:xen/arch/x86/i387.c:39-105` is byte-identical to `r44` and still unfixed.
- **`xsa-history.tsv`:** Lists `XSA-52` (`7bd9dc3adfbb`), `XSA-53` (`c6ae65db36b9`), `XSA-62`, `XSA-165` (`81818b3f2775`), `XSA-172` (`7bd9dc3adfbb`), and `XSA-267` (`243435bf67e8`) on `xen/arch/x86/i387.c`. None of them moved the `cpu_bug_fpu_ptrs` check into the `.fixup` recovery path or sanitized `mxcsr` before the check.
- **Tracker (`/srv/qubes-lab/tracker` on `aws`):** Word-boundary grep for `fpu_fxrstor`, `cpu_bug_fpu_ptrs`, `X86_BUG_FPU_PTRS`, `XSA-172`, `XSA-52`, and `XSA-53` found only historical XSA tables, `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:224` (which assumed `X86_BUG_FPU_PTRS` unconditionally scrubs x87 pointers), `xen-devel` mailing-list index lines for a toolchain refactor of `fpu_fxrstor`, and `r43` lazy-FPU notes (`qubes-issues#11369`). No existing finding or report covers this `.fixup` bypass.

### Comparison with `r43`
`trees/r43/xen/arch/x86/i387.c:51-106` has the exact same defect: `if ( cpu_bug_fpu_ptrs && !(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f) )` runs once before the `switch`, and both `.fixup` handlers (`r43` lines `69-80` and `89-100`) zero `*fpu_ctxt` and jump straight back to `1b` (`fxrstor`) without rerunning the clearing sequence.

### Variants (`xenidx.py`)
Ran:
- `xenidx.py similar r44:xen/arch/x86/i387.c:fpu_fxrstor -k 15`
- `xenidx.py query --tree r44 "exception fixup clears fpu context and retries fxrstor or xrstor skipping amd fpu pointer clearing" -k 15`

Hits checked:
1. **`xen/arch/x86/xstate.c:xrstor` (`382-500`, rank 2 in `similar`, rank 3 in `query`):** Same structural pattern — `if ( cpu_bug_fpu_ptrs && !(ptr->fpu_sse.fsw & ~ptr->fpu_sse.fcw & 0x003f) )` at `xstate.c:396-401` sits outside the `for ( prev_faults = faults = 0; ; ... )` retry loop (`xstate.c:408`). When `xrstor` faults `#GP` on reserved `mxcsr` bits, Stage 1 (`xstate.c:465-487`) clears `ptr->xsave_hdr.xstate_bv &= ~mask` (becoming `0` when `mask == XSTATE_ALL`), masks `mxcsr &= mxcsr_mask`, and retries `xrstor` without rerunning lines `396-401`. Unlike `fpu_fxrstor`, clearing `xstate_bv[0]` to `0` requests architectural x87 init rather than a legacy restore with `fsw == 0`; whether pre-Fam17h AMD hardware (`Fam15h`/`Fam16h`) clears FIP/FDP/FOP on `XRSTOR` with `xstate_bv[0] == 0` cannot be verified from source alone (though commit `8dcf9f011345` originally guarded the workaround with `xstate_bv & XSTATE_FP`, suggesting hardware init clears them). Still a structural variant worth checking on `xstate.c`'s own chunk.
2. **`xen/arch/x86/x86_emulate/blk.c:x86_emul_blk` (`20-371`, rank 9 in `similar`, rank 7 in `query`) and `xen/arch/x86/x86_emulate/0fae.c:x86emul_0fae` (`16-213`, rank 10 in `similar`, rank 6 in `query`):** Emulated guest `FXRSTOR` explicitly validates `generate_exception_if(fxsr->mxcsr & ~mxcsr_mask, X86_EXC_GP, 0)` at `blk.c:280` before executing `fxrstor`/`fxrstorq` and operates only on the already-restored current guest vCPU's FPU state (no cross-domain leak).
3. **`xen/arch/x86/hvm/emulate.c:hvmemul_put_fpu` (`2548-2619`, rank 15 in both):** Calls `vcpu_restore_fpu(curr)` only to back out or update FIP/FDP/FOP for the current HVM vCPU after `vcpu_save_fpu(curr)` (no guest-crafted invalid `mxcsr`).
4. Remaining hits in `xen/arch/x86/i387.c` (`fpu_xrstor`, `vcpu_restore_fpu`, `fpu_fxsave`, `vcpu_reset_fpu`, `fpu_xsave`, `vcpu_save_fpu`, `vcpu_setup_fpu`, `vcpu_init_fpu`, `vcpu_destroy_fpu`) and `xen/arch/x86/xstate.c:xsave`: none use a `#GP` fixup retry path.

### Optional features, modes, and parameters
| Feature / mode / parameter | Qubes default | Source of default | Guest can change? |
|---|---|---|---|
| `xsave` Xen boot param (`!cpu_has_xsave` required for `fpu_fxrstor`) | `xsave=1` (`use_xsave = true`); `cpu_has_xsave` follows host CPUID | `xen/arch/x86/xstate.c:867-868`; `qubes-vmm-xen/xen.spec.in` does not pass `xsave=0` | No (host CPU / Xen boot cmdline) |
| Host CPU `X86_BUG_FPU_PTRS` (`!RSTR_FP_ERR_PTRS`) | Set automatically on pre-Fam17h AMD CPUs | `xen/arch/x86/cpu/amd.c:1110-1111` | No (host hardware) |
| Guest `virt_mode` (PV required for `default_initialise_vcpu` -> `vcpu_setup_fpu`) | `pvh` for AppVMs, `hvm` for PCI-passthrough qubes; PV64 only for Linux stub domains (`type="stubdom-linux"`) | `qubes-core-admin/qubes/vm/qubesvm.py:261-268`; `qubes-core-admin/templates/libvirt/xen.xml:196-197` | No (dom0/qubesd sets domain type) |
| PV stubdom `max_vcpus` (`>= 2` needed for an uninitialised vCPU in `VCPUOP_initialise`) | `1` (`dm_config->b_info.max_vcpus = 1`) | `tools/libs/light/libxl_dm.c:2085` | No (dom0/libxl sets `max_vcpus`) |
| `CONFIG_XSM` | Off (`# CONFIG_XSM is not set`) | `trees/r44/xen/.config` | No (build-time) |

### Ratings
- `defect: high` — Code unambiguously skips the XSA-52 / XSA-172 `cpu_bug_fpu_ptrs` clearing block before `fxrstor`/`fxrstorq` when pre-fault `fsw & ~fcw & 0x003f != 0`, and the `#GP` `.fixup` handler zeroes `fpu_ctxt` (`fsw = 0`) and retries `fxrstor`/`fxrstorq` directly at `1b` without rerunning the clearing sequence, directly defeating the cross-domain FIP/FDP/FOP leak mitigation.
- `trigger under Qubes defaults: low` — Requires both legacy pre-Fam17h AMD hardware without XSAVE (or `xsave=0`) **and** a multi-vCPU PV domain able to call `VCPUOP_initialise` on an uninitialised vCPU; Qubes OS defaults run AppVMs as PVH and PV64 stub domains with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so no default Qubes guest can reach the `VCPUOP_initialise` -> `vcpu_setup_fpu` path unless a user configures a multi-vCPU PV qube on an affected AMD host.
