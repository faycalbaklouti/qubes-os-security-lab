# Findings — Chunk X44-0032 (`xen/arch/x86/hvm/emulate.c:1474-2946`)

## LEAD X44-0032-01 | xen/arch/x86/hvm/emulate.c:2129 | hvmemul_rep_stos honors guest EFLAGS.DF during CLZERO emulation, causing ASSERT failure and backward zeroing/underflow

### Path from attacker to the line
1. An HVM or PVH guest on an AMD host with `X86_FEATURE_CLZERO` sets `EFLAGS.DF = 1` (`STD`) and executes `CLZERO` (`0f 01 fc`) with `RAX` pointing to a guest linear address whose GFN triggers a nested page fault (MMIO page such as LAPIC/HPET/QEMU MMIO, or write-protected `p2m_ram_ro`).
2. `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2982`) -> `svm_do_nested_pgfault()` -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81`) -> `handle_mmio()` (`xen/arch/x86/include/asm/hvm/emulate.h:90`) -> `hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")` (`xen/arch/x86/hvm/io.c:53`).
3. `hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2829`) -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()`. `hvmemul_validate()` (`emulate.c:1819`) calls `x86_insn_is_mem_access()`, which explicitly returns `true` for `CLZERO` (`xen/arch/x86/x86_emulate/util.c:102-104`).
4. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:2938`) -> `x86emul_0f01()` (`xen/arch/x86/x86_emulate/0f01.c:220-237`), which computes `base &= ~(limit - 1)` and `nr_reps = limit / sizeof(zero)` (typically `64 / 8 = 8`) without calling `truncate_ea_and_reps()` and without clearing `EFLAGS.DF`, then calls `ops->rep_stos(&zero, s->ea.mem.seg, base, sizeof(zero), &nr_reps, ctxt)` -> `hvmemul_rep_stos()` (`xen/arch/x86/hvm/emulate.c:2114`).
5. `hvmemul_rep_stos()` reads `bool df = ctxt->regs->eflags & X86_EFLAGS_DF;` (`emulate.c:2129`), and calls `hvmemul_virtual_to_linear()` (`emulate.c:2130`, which checks `eflags & X86_EFLAGS_DF` at `emulate.c:987-998`), `hvmemul_linear_to_phys()` (`emulate.c:2150`, which sets `reverse` from `eflags & X86_EFLAGS_DF` at `emulate.c:880`), and finally applies `if ( df ) gpa -= bytes - bytes_per_rep;` (`emulate.c:2203-2204`) or passes `df` to `hvmemul_do_mmio_buffer()` (`emulate.c:2236`).

### What the attacker controls and what goes wrong
The guest controls `EFLAGS.DF` (`STD`), `RAX` (aligned down to cache-line boundary `base`), and its page-table mappings. `CLZERO` is architecturally independent of `EFLAGS.DF` and always zeroes `[base, base + cache_line_size)` forwards, and `x86emul_0f01()` updates `base += nr_reps * sizeof(zero)` forwards (`0f01.c:240`). However, `hvmemul_rep_stos()` and its helpers treat every `rep_stos` call as a `STOS` instruction obeying `EFLAGS.DF` and assuming `truncate_ea_and_reps()` has prevented effective-address underflow:

```c
/* xen/arch/x86/x86_emulate/0f01.c:231-241 */
        base &= ~(limit - 1);
        if ( ops->rep_stos )
        {
            unsigned long nr_reps = limit / sizeof(zero);

            rc = ops->rep_stos(&zero, s->ea.mem.seg, base, sizeof(zero),
                               &nr_reps, ctxt);
            if ( rc == X86EMUL_OKAY )
            {
                base += nr_reps * sizeof(zero);
                limit -= nr_reps * sizeof(zero);
            }
```

```c
/* xen/arch/x86/hvm/emulate.c:2129-2131, 2202-2206, 2234-2237 */
    bool df = ctxt->regs->eflags & X86_EFLAGS_DF;
    int rc = hvmemul_virtual_to_linear(seg, offset, bytes_per_rep, reps,
                                       hvm_access_write, hvmemul_ctxt, &addr);
...
        /* Adjust address for reverse store. */
        if ( df )
            gpa -= bytes - bytes_per_rep;

        rc = hvm_copy_to_guest_phys(gpa, buf, bytes, curr);
...
    case p2m_mmio_dm:
        latch_linear_to_phys(hvio, addr, gpa, 1);
        return hvmemul_do_mmio_buffer(gpa, reps, bytes_per_rep, IOREQ_WRITE, df,
                                      p_data);
```

```c
/* xen/arch/x86/hvm/emulate.c:987-999 */
    if ( (hvmemul_ctxt->ctxt.regs->eflags & X86_EFLAGS_DF) && (reps > 1) )
    {
        /*
         * x86_emulate() clips the repetition count to ensure we don't wrap
         * the effective-address index register. Hence this assertion holds.
         */
        ASSERT(offset >= ((reps - 1) * bytes_per_rep));
        okay = hvm_virtual_to_linear_addr(
            seg, reg, offset - (reps - 1) * bytes_per_rep,
            reps * bytes_per_rep, access_type,
            hvmemul_get_seg_reg(x86_seg_cs, hvmemul_ctxt), linear);
        *linear += (reps - 1) * bytes_per_rep;
```

Consequences:
- **Debug-build host crash (`shown`)**: With `EFLAGS.DF = 1` and `RAX = 0` (`offset = 0`, `reps = 8`, `bytes_per_rep = 8`), `offset >= (reps - 1) * bytes_per_rep` (`0 >= 56`) is false, firing `ASSERT()` at `emulate.c:993` and crashing a debug hypervisor.
- **Release-build unsigned underflow and backward zeroing (`shown`)**: On Qubes release builds (`CONFIG_DEBUG` is not set), `offset - 56` wraps to `0xffffffffffffffc8` in 64-bit mode (which passes `hvm_virtual_to_linear_addr`'s canonical check `(long)addr < 0 ? addr : last_byte` at `hvm.c:2623` because `0xffffffffffffffc8` is canonical, then `*linear += 56` wraps back to `0`). For any `base >= 0x40` (or `base = 0` with guest-mapped `0xfffffffffffff000`), `hvmemul_rep_stos` issues backward MMIO writes (`df = 1`) at `[gpa - 56, gpa + 8)` or subtracts `56` from `gpa` before `hvm_copy_to_guest_phys()` instead of zeroing `[gpa, gpa + 64)`. No host memory corruption occurs on release builds because `buf` is filled forward with host `DF = 0` and guest writes stay confined to the guest's own P2M/MMIO space.

### Preconditions under Qubes defaults
- Attacker: any HVM or PVH guest (ring 3 or ring 0, since `CLZERO` is unprivileged).
- Host CPU: AMD processor with `X86_FEATURE_CLZERO` (Zen and newer; Qubes runs on AMD hosts such as `amd1bm`). `CLZERO` is marked `/*A` in `xen/include/public/arch-x86/cpufeatureset.h:253` (exposed to all HVM/PVH guests by default when present on host).
- Build config: Qubes ships with `# CONFIG_DEBUG is not set` (`xen/.config`), so the `ASSERT()` crash does not trigger on stock Qubes release builds; only the release-build backward zeroing/underflow triggers on stock Qubes.

### Decisive observation for a lab test
- On a debug build of Xen on an AMD host with `CLZERO`, an HVM/PVH guest executing `STD; XOR %RAX, %RAX; CLZERO` against a linear address `0` mapped to an MMIO GFN triggers `Assertion 'offset >= ((reps - 1) * bytes_per_rep)' failed at arch/x86/hvm/emulate.c:993` on the Xen serial console.
- On a release build of Xen on an AMD host with `CLZERO`, an HVM/PVH guest executing `STD; CLZERO` against an MMIO address at page offset `0x40` (for example, an internal MMIO handler page or QEMU MMIO region) causes Xen to emit writes to offsets `0x40, 0x38, ..., 0x08` (descending) instead of `0x40, 0x48, ..., 0x78` (ascending).

### Duplicate search
- Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47`): `git log -L 2114,2239:xen/arch/x86/hvm/emulate.c` (latest `688845071d`) and `xen/arch/x86/x86_emulate/0f01.c:220-245` still have the exact same code; not fixed upstream.
- `xsa-history.tsv`: no XSA covers `CLZERO` or `DF` in `hvmemul_rep_stos`.
- Tracker (`/srv/qubes-lab/tracker`): grep for `hvmemul_rep_stos` and `clzero` returned no prior finding or advisory on this defect.

### r43 parity
- Identical in `r43`: `xen/arch/x86/hvm/emulate.c:2108-2233` (`hvmemul_rep_stos`) and `xen/arch/x86/x86_emulate/0f01.c:219-255` (`CLZERO`) have the exact same `df` handling and missing `DF` suppression.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_rep_stos` and `query "emulate repeated memory store or string operation using EFLAGS direction flag DF"` returned `hvmemul_rep_movs`, `hvmemul_rep_outs`, `hvmemul_rep_ins`, `x86_emulate`, and `xen/arch/x86/pv/emul-priv-op.c:rep_outs`.
- Checked all callers of `rep_ins`, `rep_outs`, `rep_movs`, `rep_stos` across `xen/arch/x86/x86_emulate/`: `INS`, `OUTS`, `MOVS`, and `STOS` in `x86_emulate.c:1824,1866,2179-2180,2226` all call `truncate_ea_and_reps()` and architecturally depend on `EFLAGS.DF`. `CLZERO` (`0f01.c:236`) is the sole non-string caller of any `rep_*` hook. `pv/emul-priv-op.c:rep_outs` is only called by `OUTS` (after `truncate_ea_and_reps()`).

### Feature / mode defaults under Qubes
- `X86_FEATURE_CLZERO`: enabled by default for all HVM/PVH guests on AMD CPUs that support it (`xen/include/public/arch-x86/cpufeatureset.h:253`, attribute `A` = available to all guests by default; not disabled by `libxl` or `qubes-core-admin`). The guest cannot enable it on Intel CPUs.
- `CONFIG_DEBUG`: off in Qubes shipped Xen (`xen/.config`: `# CONFIG_DEBUG is not set`); guest cannot change it.

### Ratings
- `defect: high` — Clear invariant violation (`0f01.c` violates `hvmemul_rep_stos` / `hvmemul_virtual_to_linear`'s `DF` and `truncate_ea_and_reps` preconditions, triggering `ASSERT` on debug builds and backward zeroing/address underflow on release builds).
- `trigger under Qubes defaults: low` — Reached easily by any HVM/PVH guest on AMD hosts, but Qubes ships release Xen (`CONFIG_DEBUG=n`), where the impact is confined to guest-visible backward zeroing of the guest's own memory/MMIO with no host crash or cross-domain impact.

---

## LEAD X44-0032-02 | xen/arch/x86/hvm/emulate.c:2317 | hvmemul_read_cr indexes curr->arch.hvm.guest_cr[reg] without array_access_nospec()

### Path from attacker to the line
1. On AMD SVM (default Qubes AMD host), an HVM/PVH guest executes a non-`MOV` CR0 instruction (`CLTS`, `SMSW`, or `LMSW`) on vCPU 0, causing `VMEXIT_CR0_READ` / `VMEXIT_CR0_WRITE` with `vmcb->ei.mov_cr.mov_insn == 0`, which bypasses `svm_vmexit_do_cr_access()` (`xen/arch/x86/hvm/svm/svm.c:2885-2888`) and calls `hvm_emulate_one_insn(x86_insn_is_cr_access, "CR access")` with `cached_insn_len == 0` (`svm.c` only populates `cached_insn_len` on `VMEXIT_NPF` and `VMEXIT_EXCEPTION_PF`). A second guest vCPU concurrently replaces the instruction bytes at `RIP` with `MOV r64, CRn` (`0f 20 /r`, optionally with `REX.R` or `LOCK` prefix under `CR8_LEGACY`), which passes `x86_insn_is_cr_access()` (`xen/arch/x86/x86_emulate/util-xen.c:91`). (Alternatively, directly reached without a race on AMD CPUs lacking `DecodeAssists`, or via `vmx_realmode()` when `unrestricted_guest=0`.)
2. `hvm_emulate_one_insn()` (`xen/arch/x86/hvm/io.c:60`) -> `hvm_emulate_one()` (`emulate.c:2829`) -> `_hvm_emulate_one()` (`emulate.c:2759`) -> `x86_emulate()`.
3. `x86emul_decode()` (`xen/arch/x86/x86_emulate/decode.c:782-787`) decodes `modrm_reg` (0..15 with `REX.R`, or up to 23 if both `REX.R` and `LOCK` with `vcpu_has_cr8_legacy()`).
4. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:3570-3573`) calls `ops->read_cr(modrm_reg, &dst.val, ctxt)` -> `hvmemul_read_cr()` (`xen/arch/x86/hvm/emulate.c:2303`).
5. `hvmemul_read_cr()` switches on `reg` (`emulate.c:2311-2326`) and reads `curr->arch.hvm.guest_cr[reg]` at line 2317 without `array_access_nospec()` / `array_index_nospec()`.

### What the attacker controls and what goes wrong
The guest controls `reg` (0..15 via `ModRM.reg` + `REX.R`, or 0..23 with `LOCK` prefix when `vcpu_has_cr8_legacy()` is true). `curr->arch.hvm.guest_cr` has 5 `unsigned long` elements (`xen/arch/x86/include/asm/hvm/vcpu.h:111`), followed immediately in `struct hvm_vcpu` by `guest_efer`, `hw_cr[5]` (containing Xen shadow/host-visible CR3/CR0/CR4), `struct vlapic`, `tm_lock`/`tm_list` (Xen heap pointers), and `monitor_table` (hypervisor page-table MFN).

```c
/* xen/arch/x86/hvm/emulate.c:2311-2326 */
    switch ( reg )
    {
    case 0:
    case 2:
    case 3:
    case 4:
        val = curr->arch.hvm.guest_cr[reg];
        break;

    case 8:
        val = (vlapic_get_reg(vcpu_vlapic(curr), APIC_TASKPRI) & 0xf0) >> 4;
        break;

    default:
        return X86EMUL_UNHANDLEABLE;
    }
```

Compare with `hvm_mov_from_cr()` in `xen/arch/x86/hvm/hvm.c:2231-2238`, where Xen explicitly added `array_access_nospec()` in commit `f178a00c3017` ("x86/hvm: block speculative out-of-bound accesses") for the exact same `switch` over `curr->arch.hvm.guest_cr`:

```c
/* xen/arch/x86/hvm/hvm.c:2231-2238 */
    switch ( cr )
    {
    case 0:
    case 2:
    case 3:
    case 4:
        val = array_access_nospec(curr->arch.hvm.guest_cr, cr);
        break;
```

Consequences:
- **Missing Spectre-v1 bounds-check hardening (`shown`)**: Under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (enabled in Qubes `xen/.config`), if the branch guarding the `switch` mispredicts into the `case 0/2/3/4` arm with guest-controlled `reg >= 5` (e.g. `5..15` or `16..23`), `curr->arch.hvm.guest_cr[reg]` speculatively loads up to 19 `unsigned long` slots (152 bytes) past the end of `guest_cr[5]` in `struct hvm_vcpu`.
- **Speculative info leak of hypervisor `struct hvm_vcpu` fields (`inferred`)**: Whether the compiler emits a range-checked branch vs. per-value comparisons and whether a usable cache-line transmission gadget follows `*pval = val` depends on the compiled assembly and CPU microarchitecture; `hvmemul_read_cr` only returns `val` into `dst.val` (a guest register), without directly dereferencing `val` as a pointer in `hvmemul_read_cr`.

### Preconditions under Qubes defaults
- Attacker: HVM or PVH guest kernel (ring 0; `x86_emulate.c:3557` enforces `mode_ring0()` before calling `ops->read_cr`).
- Build config: `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes `xen/.config`.
- Reachability with guest-controlled `reg >= 5`:
  - On AMD SVM with `DecodeAssists` (default on modern AMD CPUs): requires a 2-vCPU guest racing an un-cached CR0 exit (`CLTS`/`SMSW`/`LMSW` with `mov_insn == 0`) against overwriting the instruction bytes with `MOV r64, CRn`.
  - On Intel VMX with `unrestricted_guest=1` (default on modern Intel CPUs): `EXIT_REASON_CR_ACCESS` calls `hvm_mov_from_cr()` (which already has `array_access_nospec`), not `hvmemul_read_cr()`; `MOV r64, CRn` does not pass `x86_insn_is_mem_access()`, so reaching `hvmemul_read_cr(modrm_reg)` on Intel requires `unrestricted_guest=0` (`vmx_realmode`), `hvm_fep` (disabled), or `vm_event` (disabled).
- Could not establish without inspecting the compiled `xen-syms` disassembly of `hvmemul_read_cr` whether gcc 14.3.1 lowers the `switch` to a range check + indexed load `guest_cr[reg]` vs. separate `cmp`/`je` branches per case.

### Decisive observation for a lab test
- Inspect `objdump -d` of `hvmemul_read_cr` in the shipped Qubes `xen-syms` binary: confirm whether the `case 0/2/3/4` path emits an indexed load `mov 0x...(%rax,%reg,8), ...` guarded only by a conditional branch without an `sbb`/`and` nospec mask (whereas `hvm_mov_from_cr` emits the `array_access_nospec` mask).

### Duplicate search
- Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47`): `xen/arch/x86/hvm/emulate.c:2318` still reads `curr->arch.hvm.guest_cr[reg]` directly without `array_access_nospec()`.
- `xsa-history.tsv`: no XSA covers `hvmemul_read_cr`.
- Tracker (`/srv/qubes-lab/tracker`): grep for `hvmemul_read_cr` returned no prior finding or advisory.

### r43 parity
- Identical in `r43`: `xen/arch/x86/hvm/emulate.c:2311` reads `curr->arch.hvm.guest_cr[reg]` without `array_access_nospec()`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_read_cr` and `query "read guest control register from guest_cr array indexed by guest register number"` returned:
  - `xen/arch/x86/hvm/hvm.c:hvm_mov_from_cr` (2237): already hardened with `array_access_nospec(curr->arch.hvm.guest_cr, cr)`.
  - `xen/arch/x86/pv/emul-priv-op.c:read_cr` (753-794): **same pattern** at line 766 (`*val = curr->arch.pv.ctrlreg[reg];` for `case 2: case 4:`, reachable by PV64 stubdoms via `#GP` trap -> `pv_emulate_privileged_op`, though outside this chunk).
  - `hvmemul_write_cr` (2335-2389): only uses constant index `guest_cr[2]`, no variable array index.

### Feature / mode defaults under Qubes
- `CONFIG_SPECULATIVE_HARDEN_ARRAY`: `y` in Qubes `xen/.config` (guest cannot change).
- `cpu_has_svm_decode` (`DecodeAssists`): hardware feature on modern AMD CPUs (enabled by default; guest cannot disable).
- `unrestricted_guest`: defaults to `true` (`xen/arch/x86/hvm/vmx/vmcs.c:40`) on Intel CPUs supporting it; guest cannot change.
- Multi-vCPU HVM/PVH qubes: Qubes AppVMs default to 2 vCPUs (`qubes-core-admin` default `vcpus=2`), allowing the AMD SVM instruction-fetch race without extra configuration.

### Ratings
- `defect: medium` — Direct Spectre-v1 hardening omission matching the exact pattern hardened in `hvm_mov_from_cr()` by `f178a00c3017`, though practical speculative leak requires both compiler-emitted indexed load and a downstream transmission gadget.
- `trigger under Qubes defaults: low` — Requires ring 0 in a multi-vCPU HVM/PVH guest on an AMD host racing a CR0 exit (not directly reachable on modern Intel hosts with `unrestricted_guest=1`), plus a usable speculative transmission channel.

---

## LEAD X44-0032-03 | xen/arch/x86/hvm/emulate.c:2469 | hvmemul_cache_op swallows X86EMUL_EXCEPTION from hvmemul_virtual_to_linear while leaving ctxt->event_pending set

### Path from attacker to the line
1. An HVM/PVH domain with `cache_flush_permitted(d)` true (under Qubes defaults: a driver domain with passed-through PCI devices such as `sys-net` or `sys-usb`) reaches `x86_emulate()` without the `x86_insn_is_mem_access` filter (which explicitly rejects `CLFLUSH`, `CLFLUSHOPT`, and `CLWB` at `xen/arch/x86/x86_emulate/util.c:54-58`) — specifically via `vmx_realmode()` (`xen/arch/x86/hvm/vmx/realmode.c:105`, when `unrestricted_guest=0`), `hvm_ud_intercept()` (`hvm.c:3875`, when `CONFIG_HVM_FEP=y` and `hvm_fep=1`), or `hvm_emulate_one_vm_event()` (`emulate.c:2897`, when dom0 enables `vm_event`).
2. Guest executes `CLFLUSH`, `CLFLUSHOPT`, or `CLWB` with an operand that fails segment/canonical checks (e.g., non-canonical address in 64-bit mode, segment limit violation in protected/vm86 mode, not-present segment, or `CLWB` against an execute-only code segment).
3. `x86_emulate()` -> `x86emul_0fae()` (`xen/arch/x86/x86_emulate/0fae.c:119` or `137`) -> `ops->cache_op()` -> `hvmemul_cache_op()` (`xen/arch/x86/hvm/emulate.c:2441`).
4. `hvmemul_cache_op()` calls `hvmemul_virtual_to_linear()` (`emulate.c:2465-2470`). On failure for any user segment, `hvmemul_virtual_to_linear()` calls `x86_emul_hw_exception((seg == x86_seg_ss) ? X86_EXC_SS : X86_EXC_GP, 0, &hvmemul_ctxt->ctxt)` (`emulate.c:1027`), setting `ctxt->event_pending = true`, and returns `X86EMUL_EXCEPTION`.
5. `hvmemul_cache_op()` executes `if ( rc != X86EMUL_OKAY ) break;` (`emulate.c:2469-2470`) and falls through to `return X86EMUL_OKAY;` (`emulate.c:2510`).

### What the attacker controls and what goes wrong
The guest controls the instruction (`CLFLUSH`/`CLFLUSHOPT`/`CLWB`), segment override, segment descriptors, and effective address. Unlike `hvmemul_map_linear_addr()` six lines later (lines 2476-2477, which explicitly returns `X86EMUL_EXCEPTION`), and unlike `hvmemul_tlb_op()` (lines 2637-2649, which explicitly calls `x86_emul_reset_event(ctxt)` when squashing `INVLPG` faults), `hvmemul_cache_op()` discards `rc == X86EMUL_EXCEPTION` from `hvmemul_virtual_to_linear()` without either returning `rc` or resetting `ctxt->event_pending`:

```c
/* xen/arch/x86/hvm/emulate.c:2465-2480, 2510 */
        rc = hvmemul_virtual_to_linear(seg, offset, 0, NULL,
                                       op != x86emul_clwb ? hvm_access_none
                                                          : hvm_access_read,
                                       hvmemul_ctxt, &addr);
        if ( rc != X86EMUL_OKAY )
            break;

        if ( hvmemul_ctxt->seg_reg[x86_seg_ss].dpl == 3 )
            pfec |= PFEC_user_mode;

        mapping = hvmemul_map_linear_addr(addr, 0, pfec, hvmemul_ctxt);
        if ( mapping == ERR_PTR(~X86EMUL_EXCEPTION) )
            return X86EMUL_EXCEPTION;
        if ( IS_ERR_OR_NULL(mapping) )
            break;
...
    return X86EMUL_OKAY;
```

Consequences:
- **Debug-build host crash (`shown`)**: `x86_emulate()` returns `X86EMUL_OKAY` with `ctxt->event_pending == true`, immediately failing `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION));` in `x86_emulate_wrapper()` (`xen/arch/x86/x86_emulate/x86_emulate.c:8692`).
- **Release-build silent exception drop and stale `event_pending` in `vmx_realmode()` loop (`shown`)**: On release builds (`CONFIG_DEBUG=n`), `#GP(0)`/`#SS(0)` is silently suppressed and `RIP` advances past the faulting `CLFLUSH`/`CLFLUSHOPT`/`CLWB` instruction (architectural violation: SDM/APM require `#GP`/`#SS`). Furthermore, inside `vmx_realmode()` (`xen/arch/x86/hvm/vmx/realmode.c:177-203`), the same `hvmemul_ctxt` is reused across multiple emulated instructions without resetting `ctxt.event_pending`, leaving stale `event_pending = true` for subsequent instructions in the same loop (e.g. `LAR`/`LSL` or `x86_emul_hw_exception`). No host memory corruption or cross-domain leak occurs on release builds.

### Preconditions under Qubes defaults
- `cache_flush_permitted(current->domain)` must be true (`xen/arch/x86/include/asm/iocap.h:22-23`): satisfied by Qubes driver domains (`sys-net`, `sys-usb`) which have PCI devices assigned, not by ordinary AppVMs.
- Reaching `x86_emulate()` for `CLFLUSH`/`CLFLUSHOPT`/`CLWB`: blocked on `handle_mmio()` by `x86_insn_is_mem_access()` (`util.c:54-58`). Requires one of:
  - `vmx_realmode()` (only active on Intel hardware lacking `unrestricted_guest` or booted with `unrestricted_guest=0`; modern Intel Qubes hardware enables `unrestricted_guest` by default), OR
  - `hvm_fep` (`CONFIG_HVM_FEP` is NOT set in Qubes `xen/.config`), OR
  - `vm_event` emulation (unused under Qubes defaults; requires dom0 `XSM_PRIV`).
- Debug `ASSERT` crash additionally requires `CONFIG_DEBUG=y` (not set in Qubes `xen/.config`).

### Decisive observation for a lab test
- On a debug Xen build with `hvm_fep=1` (or `unrestricted_guest=0` during vm86/protected-mode transition in `vmx_realmode`), a domain with `cache_flush_permitted` (e.g., PCI passthrough or dom0) executing an emulated `CLFLUSH` on a non-canonical address or limit-violating offset triggers `Assertion 'ctxt->event_pending == (rc == X86EMUL_EXCEPTION)' failed at arch/x86/x86_emulate/x86_emulate.c:8692`. On a release build, the instruction retires without delivering `#GP(0)`/`#SS(0)`.

### Duplicate search
- Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47`): `xen/arch/x86/hvm/emulate.c:2467-2472` is identical (`if ( rc != X86EMUL_OKAY ) break;`); not fixed upstream.
- `xsa-history.tsv`: no XSA covers `hvmemul_cache_op` exception handling.
- Tracker (`/srv/qubes-lab/tracker`): grep for `hvmemul_cache_op` returned no prior finding or advisory.

### r43 parity
- Identical in `r43`: `xen/arch/x86/hvm/emulate.c:2458-2463` has the exact same `if ( rc != X86EMUL_OKAY ) break;` bug.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_cache_op` and `query "cache flush instruction emulation calling virtual_to_linear and ignoring exception return code"` returned:
  - `xen/arch/x86/hvm/emulate.c:hvmemul_tlb_op` (2634-2649): checked; properly calls `x86_emul_reset_event(ctxt)` when squashing `X86EMUL_EXCEPTION` for `INVLPG`.
  - `xen/arch/x86/pv/emul-priv-op.c:cache_op` (1236-1255): checked; only handles `WBINVD`/`WBNOINVD` (`ASSERT`), never calls `pv_emul_virt_to_linear`.
  - All other callers of `hvmemul_virtual_to_linear` in `emulate.c` (`__hvmemul_read:1405`, `hvmemul_write:1496`, `hvmemul_rmw:1540`, `hvmemul_blk:1594`, `hvmemul_cmpxchg:1741`, `hvmemul_rep_ins:1844`, `hvmemul_rep_outs:1926`, `hvmemul_rep_movs:1968/1974`, `hvmemul_rep_stos:2133`): checked; every other caller returns `rc` directly on `rc != X86EMUL_OKAY`.

### Feature / mode defaults under Qubes
- `cache_flush_permitted(d)`: `true` for Qubes driver domains (`sys-net`, `sys-usb`) with PCI passthrough (configured via `libxl` / `qubes-core-admin` PCI device assignment), `false` for ordinary AppVMs; guest cannot change it.
- `unrestricted_guest`: defaults to `true` (`xen/arch/x86/hvm/vmx/vmcs.c:40`) on modern Intel hardware; guest cannot change it.
- `CONFIG_HVM_FEP`: not set in Qubes `xen/.config`; guest cannot change it.
- `CONFIG_DEBUG`: not set in Qubes `xen/.config`; guest cannot change it.

### Ratings
- `defect: high` — Clear bug right next to the properly handled `hvmemul_map_linear_addr` exception check (`emulate.c:2476`) and `hvmemul_tlb_op` reset (`emulate.c:2647`); breaks `x86_emulate`'s `event_pending` contract (`ASSERT` crash on debug builds, swallowed `#GP`/`#SS` on release builds).
- `trigger under Qubes defaults: low` — Blocked from `handle_mmio()` by `x86_insn_is_mem_access()`, and the remaining unfiltered paths (`vmx_realmode` with `unrestricted_guest=0`, `hvm_fep`, `vm_event`) plus `CONFIG_DEBUG=y` are all off under default Qubes OS configurations on modern hardware.
