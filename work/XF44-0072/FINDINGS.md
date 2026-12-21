# Findings: Chunk X44-0072 (r44)

## LEAD X44-0072-01 | xen/arch/x86/x86_emulate/0f01.c:236 | clzero calls ops->rep_stos() with guest EFLAGS.DF=1 unmasked, causing debug ASSERT panic, backwards RAM/MMIO zeroing, and release-build domain_crash on replay

- **Path from attacker to line**:
  - HVM or PVH guest on an AMD host executes `CLZERO` (`0f 01 fc`) with `EFLAGS.DF = 1` targeting an MMIO or unmapped GPA (for example, an emulated device MMIO page or APIC/PCI BAR) -> NPT violation (`VMEXIT_NPF` in `xen/arch/x86/hvm/svm/svm.c`) -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1853`) -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81-91`) -> `hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")` (`xen/arch/x86/hvm/io.c:53-60`; `x86_insn_is_mem_access()` accepts `CLZERO` at `xen/arch/x86/x86_emulate/util.c:102-104`) -> `hvm_emulate_one()` -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:2938`) -> `x86emul_0f01()` (`xen/arch/x86/x86_emulate/0f01.c:220-256`) -> `ops->rep_stos()` (`0f01.c:236`) -> `hvmemul_rep_stos()` (`xen/arch/x86/hvm/emulate.c:2114`) -> `hvmemul_virtual_to_linear()` (`xen/arch/x86/hvm/emulate.c:987-1000`), `hvmemul_linear_to_phys()` (`emulate.c:880`), and `hvmemul_do_mmio_buffer()`/`hvmemul_do_io()` (`emulate.c:250-293, 2236`).

- **What the attacker controls and what goes wrong**:
  - The guest controls `EFLAGS.DF = 1`, `rAX` (which sets `base = rAX & ~(limit - 1)`, with `limit = clflush_size * 8 = 64` and `nr_reps = 8` on AMD Zen CPUs), segment selector/base (`s->ea.mem.seg`), and guest page tables mapping `base` to an MMIO GPA.
  - Architecturally, `CLZERO` ignores `EFLAGS.DF` and always zeroes `[base, base + limit)` forwards. However, `x86emul_0f01()` calls `ops->rep_stos()` without clearing `ctxt->regs->eflags & X86_EFLAGS_DF` and without clipping `nr_reps` as `truncate_ea_and_reps()` does for `REP STOS`.
  - Quoted code (`xen/arch/x86/x86_emulate/0f01.c:220-256`):
    ```c
    case 0xfc: /* clzero */
    {
        unsigned long zero = 0;

        vcpu_must_have(clzero);

        base = ad_bytes == 8 ? regs->r(ax) :
               ad_bytes == 4 ? regs->eax : regs->ax;
        limit = ctxt->cpuid->basic.clflush_size * 8;
        generate_exception_if(limit < sizeof(long) ||
                              (limit & (limit - 1)), X86_EXC_UD);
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
            else if ( rc != X86EMUL_UNHANDLEABLE )
                goto done;
        }
        fail_if(limit && !ops->write);
        while ( limit )
        {
            rc = ops->write(s->ea.mem.seg, base, &zero, sizeof(zero), ctxt);
            if ( rc != X86EMUL_OKAY )
                goto done;
            base += sizeof(zero);
            limit -= sizeof(zero);
        }
        break;
    }
    ```
  - Quoted callee (`xen/arch/x86/hvm/emulate.c:987-1001, 2129-2131, 2202-2206, 2234-2237`):
    ```c
    if ( (hvmemul_ctxt->ctxt.regs->eflags & X86_EFLAGS_DF) && (reps > 1) )
    {
        ASSERT(offset >= ((reps - 1) * bytes_per_rep));
        okay = hvm_virtual_to_linear_addr(
            seg, reg, offset - (reps - 1) * bytes_per_rep,
            reps * bytes_per_rep, access_type,
            hvmemul_get_seg_reg(x86_seg_cs, hvmemul_ctxt), linear);
        *linear += (reps - 1) * bytes_per_rep;
        if ( hvmemul_ctxt->ctxt.addr_size != 64 )
            *linear = (uint32_t)*linear;
    }
    ...
    bool df = ctxt->regs->eflags & X86_EFLAGS_DF;
    ...
    if ( df )
        gpa -= bytes - bytes_per_rep;
    rc = hvm_copy_to_guest_phys(gpa, buf, bytes, curr);
    ...
    case p2m_mmio_dm:
        latch_linear_to_phys(hvio, addr, gpa, 1);
        return hvmemul_do_mmio_buffer(gpa, reps, bytes_per_rep, IOREQ_WRITE, df,
                                      p_data);
    ```
  - Consequences:
    - `shown`: **Debug-build host panic**: when `EFLAGS.DF = 1` and `base < (nr_reps - 1) * sizeof(long)` (e.g., `rAX = 0`, `limit = 64`, `nr_reps = 8`, so `offset = 0 < 56`), `hvmemul_virtual_to_linear()` hits `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `hvm/emulate.c:993`.
    - `shown`: **Release-build backwards zeroing**: when `EFLAGS.DF = 1` and `base` has page offset `>= 0x40` (or `base >= 56` in contiguous pages), `hvmemul_rep_stos()` zeroes `[base - 56, base + 8)` instead of `[base, base + 64)` for RAM (`gpa -= bytes - bytes_per_rep` at `emulate.c:2203`) and issues a backwards `IOREQ_WRITE` (`df = 1`) for `p2m_mmio_dm` (`emulate.c:2236`), while `0f01.c:240-241` counts the full cache line as completed.
    - `shown`: **Release-build guest `domain_crash()` on QEMU MMIO replay at page offset `0x00`**: when `EFLAGS.DF = 1` and `base` is at offset `0x00` of a QEMU-handled `p2m_mmio_dm` page (or `base = 0` in 64-bit mode where `0 - 56 = 0xffffffffffffffc8` is canonical so `hvm_vcpu_virtual_to_linear()` succeeds and `hvmemul_linear_to_phys()` clamps `*reps = 1` across the page boundary):
      1. Pass 1: `hvmemul_do_io()` (`emulate.c:291`) clamps `p.count = (0 + 8) / 8 = 1` and sends `IOREQ_WRITE(addr = base, count = 1, df = 1)` to QEMU, returning `X86EMUL_RETRY`.
      2. Pass 2 (after QEMU response): `ops->rep_stos()` returns `X86EMUL_OKAY` with `nr_reps = 1`; `0f01.c:240-241` sets `base += 8, limit = 56`; `0f01.c:249` calls `ops->write(seg, base + 8, &zero, 8, ctxt)`, which sends a second `IOREQ_WRITE(addr = base + 8, count = 1, df = 0)` to QEMU and returns `X86EMUL_RETRY`.
      3. Pass 3 (after second QEMU response): `x86emul_0f01()` restarts from `0f01.c:236` and calls `ops->rep_stos()` at `base + 0` with `df = 1`, which mismatches the latched `STATE_IORESP_READY` (`p.addr == base + 8 != base`, `p.df == 0 != 1`) at `hvm/emulate.c:251-259` and calls `domain_crash(currd)`.
    - `shown`: **Release-build MMIO cache exhaustion on fallback**: whenever `ops->rep_stos()` returns `X86EMUL_UNHANDLEABLE` on an MMIO target (for example, `p2m_ioreq_server`, `p2m_mmio_direct`, or 32-bit `DF = 1` with `offset < 56` failing segment limit checks), `0f01.c:247-254` issues up to 8 distinct `ops->write()` calls at 8 distinct `start_gla` values, exhausting `hvio->mmio_cache[3]` (`xen/arch/x86/include/asm/hvm/vcpu.h:39`) on the 4th write and returning `X86EMUL_UNHANDLEABLE` after 3 partial writes already occurred.

- **Preconditions under Qubes defaults**:
  - Host CPU must be AMD with `CLZERO` (Zen 1 through Zen 5). Intel CPUs lack `CLZERO`, so `vcpu_must_have(clzero)` injects `#UD`.
  - Domain type: any HVM or PVH qube (even ring-3 code if given an MMIO mapping, or guest kernel).
  - XSM: off by default; no privileged op needed.
  - Debug `ASSERT` host panic requires `CONFIG_DEBUG=y`, which is off in Qubes (`# CONFIG_DEBUG is not set` in `xen/.config`). On Qubes release builds, impact is limited to guest-visible backwards zeroing and self-`domain_crash(currd)`.

- **Decisive observation for a lab test**:
  - On an AMD host running a `CONFIG_DEBUG=y` Xen build, an HVM/PVH guest mapping VA `0x0` to an MMIO GPA and executing `CLZERO` with `EFLAGS.DF = 1` and `RAX = 0` triggers a host assertion panic at `arch/x86/hvm/emulate.c:993` (`offset >= ((reps - 1) * bytes_per_rep)`).
  - On a release build on an AMD host, executing `CLZERO` with `EFLAGS.DF = 1` and `RAX` at offset `0x00` of a QEMU-backed MMIO BAR crashes the guest domain via `domain_crash()` at `arch/x86/hvm/emulate.c:259`; executing at offset `0x40` issues backwards MMIO writes to `[base - 56, base + 8)` instead of `[base, base + 64)`.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in `xen/arch/x86/x86_emulate/0f01.c:220-256` (last touched by `9ace97ab9b`, "x86emul: split off opcode 0f01 handling").
  - `xsa-history.tsv`: no XSA for `0f01.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **overlaps with `/srv/qubes-lab/tracker/work/XF44-0031/FINDINGS.md`** (which audited `hvmemul_virtual_to_linear` in `hvm/emulate.c:993` and recorded the debug `ASSERT` and backwards zeroing); this finding adds the `0f01.c` root-cause side, corrects `XF44-0031`'s note on 64-bit canonicality of `0xffffffffffffffc8` (it is canonical), and identifies the release-build `domain_crash` on QEMU MMIO replay at page offset `0x00` and the `mmio_cache[3]` fallback exhaustion.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/x86_emulate/0f01.c:219-255` is byte-for-byte identical to `r44` lines 220-256.

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/0f01.c:x86emul_0f01`: checked `x86_emulate()` (`x86_emulate.c:2221-2241`, `case 0xaa ... 0xab: stos`, which calls `truncate_ea_and_reps()` before `ops->rep_stos` and properly advances/retires per `nr_reps` without mixing `rep_stos` and `ops->write` in one instruction).
  - `xenidx.py query --tree r44 "emulate rep_stos or memory clear with EFLAGS DF direction flag"`: checked `hvmemul_rep_stos` (`hvm/emulate.c:2114-2239`), `hvmemul_rep_stos_discard` (`hvm/emulate.c:1652-1661`), and all grep hits for `rep_stos` in `xen/arch/x86/`. Confirmed `0f01.c:236` is the only non-`STOS` caller of `ops->rep_stos`.

- **Optional features, modes, or parameters**:
  - `X86_FEATURE_CLZERO`: Qubes default ON on AMD Zen+ hosts (`xen/include/public/arch-x86/cpufeatureset.h:253` tagged `/*A`, default policy exposed to all guests; `qubes-core-admin/templates/libvirt/xen.xml:24` uses `<cpu mode='host-passthrough'>` disabling only `vmx`, `svm`, and Ivy Bridge `rdrand`); guest cannot enable it on Intel hosts.
  - `CONFIG_DEBUG`: Qubes default OFF (`# CONFIG_DEBUG is not set` in `xen/.config`); guest cannot change it.

- **Ratings**:
  - `defect: high` — clear architectural and contract violation in `0f01.c:236` producing a debug-build host `ASSERT` panic, release-build wrong-address zeroing, and release-build guest `domain_crash()`.
  - `trigger under Qubes defaults: low` — AMD hosts only, and Qubes release builds compile out `ASSERT`, leaving only guest-local wrong zeroing or self-`domain_crash(currd)` with no host crash or cross-domain impact.

---

## LEAD X44-0072-02 | xen/arch/x86/x86_emulate/0fae.c:190 | 64-bit wrfsbase/wrgsbase are truncated to 32-bit and wrgsbase zeroes upper 32 bits of the guest GPR due to prefix-blind decode in decode_twobyte()

- **Path from attacker to line**:
  - 64-bit HVM or PVH guest executes `WRFSBASE %r64` (`F3 48 0F AE /2`, `mod=3`) or `WRGSBASE %r64` (`F3 48 0F AE /3`, `mod=3`) on an emulated path (`hvm_emulate_one()` via `hvm_emulate_one_vm_event()`, `hvm_ud_intercept()` with `HVM_FEP`, or `vmx_realmode`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1288`) -> `x86emul_decode()` (`xen/arch/x86/x86_emulate/decode.c:1080-1081, 1791`) -> `decode_twobyte()` (`decode.c:826-842`) -> `x86_emulate()` operand setup (`x86_emulate.c:1497-1508`) -> `x86emul_0fae()` (`x86_emulate.c:5174-5178` -> `xen/arch/x86/x86_emulate/0fae.c:164-202`) -> `x86_emulate()` writeback (`x86_emulate.c:8304-8315`).
  - Secondary path reachable via MMIO exit + instruction modification: `F3 0F AE /2 [mem]` or `66 0F AE /2 [mem]` (`modrm_mod != 3`, accepted by `x86_insn_is_mem_access()` at `util.c:31-61`) -> `x86_emulate.c:1366` performs an emulated 4-byte memory read before `0fae.c:82` or `0fae.c:169` rejects the encoding.

- **What the attacker controls and what goes wrong**:
  - The guest controls the `F3` + `REX.W` prefixes, ModRM `reg` (`2` for `wrfsbase`, `3` for `wrgsbase`) and `rm` register, and the 64-bit source GPR value.
  - Quoted code (`xen/arch/x86/x86_emulate/decode.c:826-842`):
    ```c
    case 0xae:
        ctxt->opcode |= MASK_INSR(s->vex.pfx, X86EMUL_OPC_PFX_MASK);
        /* fall through */
    case X86EMUL_OPC_VEX(0, 0xae):
        switch ( s->modrm_reg & 7 )
        {
        case 2: /* {,v}ldmxcsr */
            s->desc = DstImplicit | SrcMem | Mov;
            s->op_bytes = 4;
            break;

        case 3: /* {,v}stmxcsr */
            s->desc = DstMem | SrcImplicit | Mov;
            s->op_bytes = 4;
            break;
        }
        break;
    ```
  - Quoted code (`xen/arch/x86/x86_emulate/0fae.c:164-202`):
    ```c
    else if ( !s->vex.opcx && s->vex.pfx == vex_f3 )
    {
        ...
        dst->reg = decode_gpr(regs, s->modrm_rm);
        if ( !(s->modrm_reg & 2) )
        {
            /* rd{f,g}sbase */
            dst->type = OP_REG;
            dst->bytes = (s->op_bytes == 8) ? 8 : 4;
            dst->val = sreg.base;
        }
        else
        {
            /* wr{f,g}sbase */
            if ( s->op_bytes == 8 )
            {
                sreg.base = *dst->reg;
                generate_exception_if(!is_canonical_address(sreg.base),
                                      X86_EXC_GP, 0);
            }
            else
                sreg.base = (uint32_t)*dst->reg;
            fail_if(!ops->write_segment);
            if ( (rc = ops->write_segment(seg, &sreg, ctxt)) != X86EMUL_OKAY )
                goto done;
        }
    }
    ```
  - Consequences:
    - `shown`: Because `decode_twobyte()` `case 0xae:` falls into `switch (s->modrm_reg & 7)` without checking `!s->vex.pfx`, it overwrites `s->op_bytes = 4` (clobbering `s->op_bytes = 8` set from `REX.W` at `decode.c:1081`) for both `wrfsbase` (`reg = 2`) and `wrgsbase` (`reg = 3`). Consequently, `if (s->op_bytes == 8)` at `0fae.c:190` is always false: 64-bit `wrfsbase`/`wrgsbase` silently truncate the 64-bit FS/GS base to 32 bits (`0fae.c:197`) and skip the `is_canonical_address()` `#GP(0)` check (`0fae.c:193`).
    - `shown`: For `wrgsbase` (`reg = 3`), `decode.c:838` sets `s->desc = DstMem | SrcImplicit | Mov`, so `x86_emulate.c:1497-1508` sets `dst.type = OP_REG`, `dst.bytes = 4`, and `dst.val = *(uint32_t *)dst.reg`. Because `0fae.c:187-201` never resets `dst->type = OP_NONE`, post-execution writeback at `x86_emulate.c:8312` executes `*dst.reg = (uint32_t)dst.val`, silently zeroing the upper 32 bits of the guest's source GPR.
    - `shown`: For `F3 0F AE /2 [mem]` and `66 0F AE /2 [mem]` (`modrm_mod != 3`), `decode.c:833` sets `SrcMem` (`op_bytes = 4`), causing `x86_emulate.c:1366` to issue a spurious 4-byte guest/MMIO read before `0fae.c:82` (`#UD`) or `0fae.c:169` (`X86EMUL_UNHANDLEABLE`) rejects the instruction.

- **Preconditions under Qubes defaults**:
  - `WRFSBASE` / `WRGSBASE` require `CR4.FSGSBASE` and 64-bit mode, and must enter `x86_emulate()`. Under Qubes defaults, `x86_insn_is_mem_access()` returns `false` for `modrm_mod == 3` (`0f ae`), `CONFIG_HVM_FEP` is off (`# CONFIG_HVM_FEP is not set`), and `vm_event` introspection is off, so register-only `wrfsbase`/`wrgsbase` are not emulated during normal HVM/PVH operation.
  - Even if emulated, impact is limited to guest-internal state corruption (wrong FS/GS base and zeroed upper 32 bits of the guest's own GPR), with no Xen crash or cross-domain effect.

- **Decisive observation for a lab test**:
  - Running `x86_emulate()` (for example via `tools/tests/x86_emulator` or an `HVM_FEP`-prefixed instruction) on `F3 48 0F AE D0` (`wrfsbase %rax`) and `F3 48 0F AE D8` (`wrgsbase %rax`) with `RAX = 0xffff800012345678` results in `FS.base == 0x0000000012345678`, `GS.base == 0x0000000012345678`, and after `wrgsbase`, `RAX == 0x0000000012345678` (upper 32 bits zeroed); passing non-canonical `RAX = 0x0000800000000000` succeeds without raising `#GP(0)`.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in `xen/arch/x86/x86_emulate/decode.c:838-854` (unchanged since `1939403104`) and `xen/arch/x86/x86_emulate/0fae.c:164-202` (unchanged since `3e957de632`).
  - `xsa-history.tsv`: no matching XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding for `wrfsbase`/`wrgsbase` or `decode_twobyte` `0xae`.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/x86_emulate/0fae.c` is byte-for-byte identical to `r44`, and `trees/r43/xen/arch/x86/x86_emulate/decode.c:822-838` has the exact same prefix-blind `case 0xae:`.

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/0fae.c:x86emul_0fae` and `xenidx.py query --tree r44 "x86 emulator register operand writeback dst.bytes op_bytes decode"`: checked `decode_twobyte()` (`decode.c:734-896`), `decode_0f38()` (`decode.c:899-958`), and `decode_onebyte()` (`decode.c:628-731`). Other `case` blocks in `decode_twobyte()` (`0x78`, `0x7e`, `0xf0`) explicitly check `s->vex.pfx` before rewriting `s->desc`/`s->op_bytes`; `case 0xae:` is the only one that falls through unconditionally into a shared `modrm_reg` switch. `rdfsbase` (`reg = 0`) and `rdgsbase` (`reg = 1`) escape corruption only because `decode.c:830` only matches `case 2` and `case 3`.

- **Optional features, modes, or parameters**:
  - `X86_FEATURE_FSGSBASE`: Qubes default ON (`xen/include/public/arch-x86/cpufeatureset.h:188` tagged `/*A`, exposed by default via `<cpu mode='host-passthrough'>` in `qubes-core-admin/templates/libvirt/xen.xml:24`).
  - `CONFIG_HVM_FEP`: Qubes default OFF (`# CONFIG_HVM_FEP is not set` in `xen/.config`); guest cannot change it.
  - `vm_event` introspection: Qubes default OFF (dom0-only control); guest cannot change it.

- **Ratings**:
  - `defect: high` — 64-bit `wrfsbase`/`wrgsbase` emulation is completely broken (32-bit base truncation, missing canonicality `#GP`, and GPR upper-half corruption on `wrgsbase`).
  - `trigger under Qubes defaults: low` — register-only instructions are not reached by normal Qubes HVM/PVH exits (`HVM_FEP` and `vm_event` are off), and impact is guest-local state corruption only.

---

## LEAD X44-0072-03 | xen/arch/x86/x86_emulate/0fc7.c:37 | rdrand and rdseed never set dst->bytes, silently dropping register writeback while setting EFLAGS.CF=1

- **Path from attacker to line**:
  - HVM/PVH guest executes `RDRAND r{16,32,64}` (`0F C7 /6`, `mod=3`) or `RDSEED r{16,32,64}` (`0F C7 /7`, `mod=3`, no `F3`) on an emulated path (`hvm_emulate_one()` via `vmx_realmode`, `hvm_emulate_one_vm_event()`, or `hvm_ud_intercept()` with `HVM_FEP`) -> `x86_emulate()` -> `x86emul_decode()` (`xen/arch/x86/x86_emulate/decode.c:291` `[0xc7] = { ImplicitOps|ModRM }`, `decode.c:1015` `memset(s, 0, sizeof(*s))`) -> `x86_emulate.c:5447` -> `x86emul_0fc7()` (`xen/arch/x86/x86_emulate/0fc7.c:34-58` for `rdrand`, `0fc7.c:77-100` for `rdseed`) -> `x86_emulate.c:8304-8315` writeback.

- **What the attacker controls and what goes wrong**:
  - The guest supplies a `RDRAND` or `RDSEED` instruction with 16-, 32-, or 64-bit operand size (`s->op_bytes` in `{2, 4, 8}`).
  - Because `twobyte_table[0xc7]` is `{ ImplicitOps|ModRM }` (`DstImplicit | SrcImplicit | ModRM`), neither `x86emul_decode()` nor `x86_emulate()` sets `s->ea.bytes` (it stays `0` from `memset(s, 0, sizeof(*s))` at `decode.c:1015`).
  - Quoted code (`xen/arch/x86/x86_emulate/0fc7.c:34-58, 71-99` and `xen/arch/x86/x86_emulate/x86_emulate.c:8304-8315`):
    ```c
    /* 0fc7.c */
        case 6: /* rdrand */
            generate_exception_if(s->vex.pfx >= vex_f3, X86_EXC_UD);
            host_and_vcpu_must_have(rdrand);
            *dst = s->ea;
            switch ( s->op_bytes )
            {
            case 2:
                asm ( "rdrand %w0" ASM_FLAG_OUT(, "; setc %1")
                      : "=r" (dst->val), ASM_FLAG_OUT("=@ccc", "=qm") (carry) );
                break;
            ...
            }
            regs->eflags &= ~EFLAGS_MASK;
            if ( carry )
                regs->eflags |= X86_EFLAGS_CF;
            break;

        case 7: /* rdseed / rdpid */
            if ( s->vex.pfx == vex_f3 ) /* rdpid */
            {
                ...
                *dst = s->ea;
                dst->val = msr_val;
                dst->bytes = 4;
                break;
            }
            generate_exception_if(s->vex.pfx >= vex_f3, X86_EXC_UD);
            host_and_vcpu_must_have(rdseed);
            *dst = s->ea;
            /* dst->bytes is never set here either */
    ...
    /* x86_emulate.c:8304-8315 */
    switch ( dst.type )
    {
    case OP_REG:
        switch ( dst.bytes )
        {
        case 1: *(uint8_t  *)dst.reg = (uint8_t)dst.val; break;
        case 2: *(uint16_t *)dst.reg = (uint16_t)dst.val; break;
        case 4: *dst.reg = (uint32_t)dst.val; break; /* 64b: zero-ext */
        case 8: *dst.reg = dst.val; break;
        }
        break;
    ```
  - Consequences:
    - `shown`: `dst->bytes` remains `0` for both `rdrand` (`0fc7.c:37`) and `rdseed` (`0fc7.c:79`), unlike `rdpid` (`0fc7.c:73`), which explicitly sets `dst->bytes = 4`.
    - `shown`: At `x86_emulate.c:8308-8314`, `switch (dst.bytes)` matches none of `1, 2, 4, 8`, so the random value in `dst.val` is discarded and `*dst.reg` is never written, while `EFLAGS.CF` is still set to `1` (`0fc7.c:56-57, 98-99`). A guest relying on emulated `RDRAND`/`RDSEED` sees success (`CF=1`) with stale/predictable register contents (zero entropy).

- **Preconditions under Qubes defaults**:
  - `RDRAND` and `RDSEED` are register-only (`OP_REG`), so `x86_insn_is_mem_access()` returns `false`. Under Qubes defaults (`CONFIG_HVM_FEP` off, `vm_event` off, Unrestricted Guest on), HVM/PVH guests execute `RDRAND`/`RDSEED` natively and do not hit emulation.
  - Emulation occurs only if `vmx_realmode` (Unrestricted Guest off), `vm_event` introspection, or `CONFIG_HVM_FEP` is active. Impact is guest-local RNG failure, not host corruption or cross-domain compromise.

- **Decisive observation for a lab test**:
  - Calling `x86_emulate()` on `0F C7 F0` (`rdrand %eax`), `48 0F C7 F0` (`rdrand %rax`), `66 0F C7 F0` (`rdrand %ax`), or `0F C7 F8` (`rdseed %eax`) with `RAX = 0x1122334455667788` returns `X86EMUL_OKAY` with `EFLAGS.CF == 1` while `RAX` remains unchanged at `0x1122334455667788`.

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in `xen/arch/x86/x86_emulate/0fc7.c:34-100` (last touched by `25cf3956b2` and `05bf9f1f0f`; introduced when `0fc7.c` was split in `0bae69c96b` or earlier).
  - `xsa-history.tsv`: no XSA for `0fc7.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding for `x86emul_0fc7` / `rdrand` / `rdseed` missing `dst->bytes`.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/x86_emulate/0fc7.c:34-105` has the exact same missing `dst->bytes = s->op_bytes` assignment (only `#ifdef HAVE_AS_RDRAND`/`HAVE_AS_RDSEED` wrappers differ).

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/0fc7.c:x86emul_0fc7` and `xenidx.py query --tree r44 "x86 emulator register operand writeback dst.bytes op_bytes decode"`: grepped all `*dst = s->ea` and `dst = ea` sites across `xen/arch/x86/x86_emulate/` (`x86_emulate.c:1498, 1776, 5020`, `fpu.c:179, 214, 361`, `0f01.c:314`, `0fc7.c:71`). Every other site sets `dst.bytes` / `s->ea.bytes`; only `0fc7.c:37` (`rdrand`) and `0fc7.c:79` (`rdseed`) omit it.

- **Optional features, modes, or parameters**:
  - `X86_FEATURE_RDRAND`: Qubes default ON except Intel Ivy Bridge `(6, 58)` / `(6, 62)` (`xen/include/public/arch-x86/cpufeatureset.h:142` `/*!A`; `qubes-core-admin/templates/libvirt/xen.xml:28-30`).
  - `X86_FEATURE_RDSEED`: Qubes default ON when host supports it (`cpufeatureset.h:206` `/*A`).
  - `CONFIG_HVM_FEP` and `vm_event`: Qubes default OFF; guest cannot enable them.

- **Ratings**:
  - `defect: high` — emulated `RDRAND` and `RDSEED` silently return success (`CF=1`) without writing any random data to the destination register.
  - `trigger under Qubes defaults: low` — register-only instructions are not emulated under Qubes defaults (`HVM_FEP` and `vm_event` off, UG on), and impact is guest-local.

---

## LEAD X44-0072-04 | xen/arch/x86/x86_emulate/blk.c:257 | blk_fxrstor and blk_fxsave clobber current->arch.xsave_area->fpu_sse in-place before mxcsr validation, violating XSAVEOPT/XSAVES coherence and causing Xen xrstor() #GP + full guest XSTATE wipe

- **Path from attacker to line**:
  - HVM or PVH guest with `>= 2` vCPUs (Qubes AppVM default: 2 vCPUs) triggers emulation of `FXRSTOR [ram_addr]` (`0f ae /1`, `mod != 3`) or `FXSAVE [ram_addr]` (`0f ae /0`, `mod != 3`) on guest RAM — for example via a 2-vCPU instruction-overwrite race on an MMIO/APIC VM exit (`handle_mmio()` -> `hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")`; `x86_insn_is_mem_access()` accepts `FXRSTOR` and `FXSAVE` at `util.c:31-61`), or via `vmx_realmode`/`vm_event` -> `_hvm_emulate_one()` (`hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:5178`) -> `x86emul_0fae()` (`0fae.c:34-77`) -> `hvmemul_get_fpu(X86EMUL_FPU_fpu)` (`hvm/emulate.c:2530`) -> `hvmemul_blk()` (`hvm/emulate.c:1605-1611`) -> `x86_emul_blk()` (`xen/arch/x86/x86_emulate/blk.c:255-311`).
  - Subsequent context switch out/in of the vCPU: `context_switch()` (`xen/arch/x86/domain.c:2112, 2136`) -> `vcpu_save_fpu()` -> `xsave()` (`xen/arch/x86/xstate.c:307-380`, executing `XSAVEOPT` or `XSAVES`) -> `vcpu_restore_fpu()` -> `xrstor()` (`xen/arch/x86/xstate.c:382-500`, executing `XRSTOR` or `XRSTORS`).

- **What the attacker controls and what goes wrong**:
  - The guest controls the 512-byte guest RAM buffer `ptr` passed to `FXRSTOR` (including `mxcsr` with reserved bits set, e.g., `0xffffffff`, and arbitrary x87/XMM register contents), guest `EFER.FFXSE`/`CR4.OSFXSR`/32-bit mode for `FXSAVE`, and timing of SSE/x87 usage (`XINUSE[1]=1, XMODIFIED[1]=0` after schedule-in).
  - Quoted code (`xen/arch/x86/x86_emulate/blk.c:14, 255-311`):
    ```c
    #  define FXSAVE_AREA ((void *)&current->arch.xsave_area->fpu_sse)
    ...
    case blk_fxrstor:
    {
        struct x86_fxsr *fxsr = FXSAVE_AREA;
        ...
        memcpy(fxsr, ptr, min(s->op_bytes,
                              (unsigned int)offsetof(struct x86_fxsr, rsvd)));
        memset(fxsr->rsvd, 0, sizeof(*fxsr) - offsetof(struct x86_fxsr, rsvd));

        generate_exception_if(fxsr->mxcsr & ~mxcsr_mask, X86_EXC_GP, 0);

        if ( s->rex_prefix & REX_W )
            asm volatile ( "fxrstorq %0" :: "m" (*fxsr) );
        else
            asm volatile ( "fxrstor %0" :: "m" (*fxsr) );
        break;
    }

    case blk_fxsave:
    {
        struct x86_fxsr *fxsr = FXSAVE_AREA;
        ...
        if ( s->op_bytes < sizeof(*fxsr) )
            /* Don't chance consuming uninitialized data. */
            memset(fxsr, 0, s->op_bytes);
        else
            fxsr = ptr;

        if ( s->rex_prefix & REX_W )
            asm volatile ( "fxsaveq %0" : "=m" (*fxsr) );
        else
            asm volatile ( "fxsave %0" : "=m" (*fxsr) );

        if ( fxsr != ptr ) /* i.e. s->op_bytes < sizeof(*fxsr) */
            memcpy(ptr, fxsr, s->op_bytes);
        break;
    }
    ```
  - Consequences:
    - `shown`: `blk_fxrstor` (`blk.c:257, 276-280`) overwrites `current->arch.xsave_area->fpu_sse` in-place (bytes 0..415 from guest `ptr` including unvalidated `mxcsr`, and zeroes bytes 416..511 including `x[FPU_WORD_SIZE_OFFSET]` at byte 511) BEFORE checking `fxsr->mxcsr & ~mxcsr_mask` at line 280.
    - `shown`: When `fxsr->mxcsr & ~mxcsr_mask != 0`, `blk_fxrstor` raises `#GP(0)` and returns `X86EMUL_EXCEPTION` without executing `fxrstor`. On return, `x86_emulate.c:8372` invokes `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, ...)` with `failed_late == false`, and `put_fpu()` (`x86_emulate.c:435-437`) does nothing because `0fae.c:71` set `s->fpu_ctrl = true`.
    - `inferred` (per Intel SDM Vol. 1 §13.9 / §13.11 modified-optimization specification): Because hardware X87 and SSE registers were never modified after the previous schedule-in `XRSTOR`/`XRSTORS` from `current->arch.xsave_area`, `XMODIFIED[0]` and `XMODIFIED[1]` remain `0`. On `XSAVEOPT`/`XSAVES`-capable Intel and AMD hosts, the next context switch out (`vcpu_save_fpu()` -> `xsave()`) omits writing the legacy `fpu_sse` region back to `current->arch.xsave_area`, leaving `fpu_sse.mxcsr` with reserved bits set while `xstate_bv` still has `X86_XCR0_SSE` set (`XINUSE[1] == 1`).
    - `shown` (from `xen/arch/x86/xstate.c:408-487`): On the next schedule-in (`vcpu_restore_fpu()` -> `xrstor(v, XSTATE_ALL)`), hardware `XRSTOR`/`XRSTORS` traps `#GP(0)` inside Xen. The `_ASM_EXTABLE` fixup catches the fault (`xstate.c:417`), emits 5 `XENLOG_WARNING` lines in debug builds (`xstate.c:452-461`), and Stage 1 recovery (`xstate.c:466`) runs `ptr->xsave_hdr.xstate_bv &= ~XSTATE_ALL`, wiping ALL extended CPU state of the vCPU (x87, SSE, AVX/YMM, AVX-512/ZMM, PKRU) even though the faulting `FXRSTOR` was required to leave architectural state unchanged. If `SSE` was not active (`XINUSE[1] == 0`) while `X87` was (`XINUSE[0] == 1, XMODIFIED[0] == 0`), the aborted `FXRSTOR`'s x87 state silently replaces the vCPU's x87 state across context switch.
    - `shown`: In `blk_fxsave` (`blk.c:291, 297-309`) when `s->op_bytes < sizeof(*fxsr)` (32-bit mode `288`, or AMD `!CR4.OSFXSR` / 64-bit ring-0 `EFER.FFXSE` `160`), `memset(fxsr, 0, s->op_bytes)` followed by `fxsave` overwrites `current->arch.xsave_area->fpu_sse` in-place without marking hardware X87/SSE modified (`XMODIFIED` stays `0`); in 32-bit mode or on AMD `cpu_bug_fpu_ptrs` CPUs, this leaves 32-bit or zeroed FIP/FDP in `xsave_area->fpu_sse` across an `XSAVEOPT`/`XSAVES` context switch.

- **Preconditions under Qubes defaults**:
  - Host CPU has `XSAVEOPT` or `XSAVES` (true on all modern Intel Ivy Bridge+ and AMD Zen+ Qubes hosts).
  - Domain type: any HVM or PVH qube (`FXSR`, `XSAVEOPT`, `XSAVES` enabled by default).
  - Requires `FXRSTOR` (or 32-bit/FFXSR `FXSAVE`) to be emulated on guest RAM (reachable under Qubes defaults via a 2-vCPU instruction-overwrite race on an MMIO/APIC exit, since Qubes AppVMs default to 2 vCPUs; or deterministically under `vm_event`/`HVM_FEP`/`vmx_realmode`).
  - XSM: off by default; no privileged op needed.
  - Note: `xrstor()`'s `_ASM_EXTABLE` recovery prevents a host crash in Xen (`domain_crash` is only reached on a 3rd consecutive fault, which Stage 2 avoids by resetting `mxcsr = MXCSR_DEFAULT` and `xstate_bv = 0`), so impact is guest-local XSTATE corruption/wipe (and debug-build warning logs), not a host crash or cross-domain leak. What could not be established from source alone: whether any specific CPU stepping exhibits unexpected `XRSTORS` behavior beyond Stage 1 recovery when `fpu_sse.rsvd`/`avl` (byte 511) is zeroed concurrently with invalid `mxcsr`.

- **Decisive observation for a lab test**:
  - On an `XSAVEOPT`/`XSAVES` host (Intel or AMD), have an HVM/PVH vCPU load a non-zero YMM/XMM value, yield so it is scheduled back in with `XINUSE[SSE]=1, XMODIFIED[SSE]=0`, trigger emulated `FXRSTOR` on a RAM buffer containing `mxcsr = 0xffffffff` (observing `#GP(0)`), yield so the vCPU context-switches out and back in, and inspect YMM/XMM registers (all wiped to zero by `xstate.c:466`, and on a debug build `xl dmesg` shows `fault#1: mxcsr=ffffffff`).

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in `xen/arch/x86/x86_emulate/blk.c:14, 255-311` (last functional touch `edb48e7645`, "x86/fpu: Combine fpu_ctxt and xsave_area in arch_vcpu", and `c80243f943`).
  - `xsa-history.tsv`: no XSA for `blk.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding for `x86_emul_blk` / `blk_fxrstor` / `FXSAVE_AREA`.

- **Other tree (`r43`) comparison**:
  - **Same bug in `r43`**: `trees/r43/xen/arch/x86/x86_emulate/blk.c:14` defines `FXSAVE_AREA` as `current->arch.fpu_ctxt`, which `trees/r43/xen/arch/x86/i387.c:317` sets to `&v->arch.xsave_area->fpu_sse`; `blk_fxrstor` (`blk.c:255-296`) and `blk_fxsave` (`blk.c:298-323`) perform the exact same in-place `memcpy`/`memset` before the `mxcsr` check.

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/blk.c:x86_emul_blk` and `xenidx.py query --tree r44 "fxsave fxrstor xsave_area fpu_sse mxcsr_mask xsaveopt"`: checked `hvmemul_put_fpu()` (`hvm/emulate.c:2548-2619`), `hvmemul_get_fpu()` (`hvm/emulate.c:2513-2546`), `fpu_xsave()`/`fpu_fxsave()`/`fpu_xrstor()`/`fpu_fxrstor()` (`i387.c`), and `xsave()`/`xrstor()` (`xstate.c`). Notably, `hvmemul_put_fpu()` explicitly calls `vcpu_restore_fpu(curr)` (`hvm/emulate.c:2618`) immediately after modifying `xsave_area->fpu_sse` so `XRSTOR` re-synchronizes hardware tracking; `blk.c` is the only code mutating `current->arch.xsave_area->fpu_sse` without a guaranteed `fxrstor`/`xrstor` afterwards.

- **Optional features, modes, or parameters**:
  - `X86_FEATURE_FXSR`: Qubes default ON (`cpufeatureset.h:105` `/*A`).
  - `X86_FEATURE_XSAVEOPT` / `X86_FEATURE_XSAVES`: Qubes default ON on host and guests (`cpufeatureset.h:181` `/*A`, `184` `/*S`, host uses `XSAVEOPT` via `alternative_io` at `xstate.c:319-323` and `XSAVES` when `v->arch.xcr0_accum & XSTATE_XSAVES_ONLY` at `xstate.c:314`).
  - `X86_FEATURE_FFXSR`: Qubes default ON on AMD hosts (`cpufeatureset.h:149` `/*A`).
  - Guest vCPU count: Qubes default 2 vCPUs for AppVMs (`qubes-core-admin`), enabling the 2-vCPU MMIO instruction-overwrite race without extra config.

- **Ratings**:
  - `defect: high` — directly violates `XSAVEOPT`/`XSAVES` architectural coherence by mutating live `current->arch.xsave_area->fpu_sse` before `#GP` validation, causing a real hardware `#GP` inside Xen's `xrstor()` and wiping all guest extended state.
  - `trigger under Qubes defaults: medium` — all required CPU features (`FXSR`, `XSAVEOPT`/`XSAVES`) and 2 vCPUs are active by default on Qubes Intel and AMD hosts, though reaching `blk_fxrstor` on RAM requires a 2-vCPU MMIO instruction-overwrite race and the consequence is guest-local XSTATE wipe (Xen's `xrstor()` extable prevents a host crash).

---

## LEAD X44-0072-05 | xen/arch/x86/x86_emulate/blk.c:358 | 16-bit MOVDIRI passes bytes=2 into blk_movdir, hitting ASSERT_UNREACHABLE() in debug builds and failing with #GP in release builds

- **Path from attacker to line**:
  - HVM guest in 16-bit mode (`CS.D == 0`, so `ctxt->addr_size == 16`) on a host/guest with `MOVDIRI` enabled executes `0F 38 F9 [ram_mem], reg` (`MOVDIRI` without `0x66` prefix) on an emulated path (`handle_mmio()` via 2-vCPU instruction-overwrite race onto RAM, or `vmx_realmode`, `vm_event`, `HVM_FEP`) -> `x86_emulate()` -> `x86emul_decode()` (`decode.c:1021` sets `s->op_bytes = 2`; `decode_0f38()` `decode.c:912-914` leaves `s->op_bytes = 2`; `decode.c:1848-1850` promotes `op_bytes` from `2` to `4` only when `X86EMUL_OPC_66` is set) -> `x86_emulate.c:7059-7068` (`case X86EMUL_OPC(0x0f38, 0xf9)`) -> `hvmemul_blk()` (`hvm/emulate.c:1611`) -> `x86_emul_blk()` (`xen/arch/x86/x86_emulate/blk.c:315-361`).

- **What the attacker controls and what goes wrong**:
  - The guest controls its code segment descriptor (`CS.D = 0`, 16-bit mode) and executes `0F 38 F9` (`MOVDIRI`) without `0x66`. Architecturally (Intel SDM Vol. 2B), `NP 0F 38 F9 /r` is always 32-bit `MOVDIRI m32, r32` (or 64-bit with `REX.W`), even in 16-bit mode, and `66 0F 38 F9` is `#UD`.
  - Quoted code (`xen/arch/x86/x86_emulate/decode.c:911-914, 1848-1850`, `x86_emulate.c:7059-7068`, `blk.c:315-360`):
    ```c
    /* decode.c */
    case 0xf6: /* adcx / adox */
    case 0xf9: /* movdiri */
        ctxt->opcode |= MASK_INSR(s->vex.pfx, X86EMUL_OPC_PFX_MASK);
        break;
    ...
    if ( s->op_bytes == 2 &&
         (ctxt->opcode & X86EMUL_OPC_PFX_MASK) == X86EMUL_OPC_66(0, 0) )
        s->op_bytes = 4;

    /* x86_emulate.c */
    case X86EMUL_OPC(0x0f38, 0xf9): /* movdiri mem,r */
        host_and_vcpu_must_have(movdiri);
        generate_exception_if(dst.type != OP_MEM, X86_EXC_UD);
        fail_if(!ops->blk);
        state->blk = blk_movdir;
        if ( (rc = ops->blk(dst.mem.seg, dst.mem.off, &src.val, op_bytes,
                            &_regs.eflags, state, ctxt)) != X86EMUL_OKAY )
            goto done;

    /* blk.c */
    case blk_movdir:
        switch ( bytes )
        {
        case sizeof(uint32_t):
            ...
        case sizeof(unsigned long):
            ...
        case 64:
            ...
        default:
            ASSERT_UNREACHABLE();
            return X86EMUL_UNHANDLEABLE;
        }
    ```
  - Consequences:
    - `shown`: `op_bytes` remains `2` and is passed as `bytes = 2` to `x86_emul_blk()`, which enters `default:` at `blk.c:357` and hits `ASSERT_UNREACHABLE()` at `blk.c:358` (host crash in `CONFIG_DEBUG=y` builds).
    - `shown`: In release builds (`# CONFIG_DEBUG is not set`), `blk.c:359` returns `X86EMUL_UNHANDLEABLE`, causing `hvm_emulate_one_insn()` to inject `#GP(0)` (or `vmx_realmode_emulate_one()` to call `domain_crash()`) instead of performing a 32-bit `MOVDIRI` store.

- **Preconditions under Qubes defaults**:
  - Requires a host CPU with `MOVDIRI` (Intel Tremont / Tiger Lake / Sapphire Rapids+) AND guest CPUID `MOVDIRI` enabled.
  - Under Qubes defaults, `X86_FEATURE_MOVDIRI` is tagged `/*a` (opt-in only, NOT in `XEN_SYSCTL_cpu_policy_hvm_default` loaded by `xg_cpuid_x86.c:601`), and `qubes-core-admin/templates/libvirt/xen.xml` does not opt in to `movdiri`; guest cannot enable it.
  - Also requires `CONFIG_DEBUG=y` for the host crash; Qubes ships `# CONFIG_DEBUG is not set`.

- **Decisive observation for a lab test**:
  - In `tools/tests/x86_emulator` (or a `CONFIG_DEBUG=y` Xen build with `cpuid=["host,movdiri=1"]`), emulating `0F 38 F9 00` (`movdiri %eax, (%bx,%si)`) with `ctxt.addr_size = 16` hits `ASSERT_UNREACHABLE()` at `xen/arch/x86/x86_emulate/blk.c:358` (or returns `X86EMUL_UNHANDLEABLE` on a release build).

- **Duplicate search**:
  - Upstream `aws:/srv/qubes-lab/repos/xen` (`dev-qubes`, HEAD `119f9b8f47`): still unfixed in `xen/arch/x86/x86_emulate/blk.c:315-361` (unchanged since `c80243f943`) and `decode.c:912, 1848`.
  - `xsa-history.tsv`: no XSA for `blk.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding for `blk_movdir` / `movdiri` 16-bit `bytes == 2`.

- **Other tree (`r43`) comparison**:
  - **Same code in `r43`**: `trees/r43/xen/arch/x86/x86_emulate/blk.c:327-373` and `decode.c` have the exact same 16-bit `op_bytes == 2` path into `default: ASSERT_UNREACHABLE()`.

- **Variants checked (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/blk.c:x86_emul_blk` and `xenidx.py query --tree r44 "movdiri movdir64b enqcmd blk switch bytes ASSERT_UNREACHABLE"`: checked `adcx`/`adox` (`0F 38 F6`, `decode.c:911`, `x86_emulate.c:6965-6989`), `movdir64b` (`66 0F 38 F8`, hardcodes `bytes = 64`), and `enqcmd`/`enqcmds` (`F2`/`F3 0F 38 F8`, hardcode `bytes = 64`). Note that `adox` (`F3 0F 38 F6`) shares the same `decode.c:911, 1848` omission in 16-bit mode (it keeps `s->op_bytes == 2` because its prefix is `F3`, not `66`, causing 16-bit `adox` to read/write 2 bytes while running 32-bit `adc` at `x86_emulate.c:6982`, though without hitting an `ASSERT`).

- **Optional features, modes, or parameters**:
  - `X86_FEATURE_MOVDIRI`: Qubes default OFF (`xen/include/public/arch-x86/cpufeatureset.h:240` tagged `/*a` opt-in only; `tools/libs/guest/xg_cpuid_x86.c:601` starts from `XEN_SYSCTL_cpu_policy_hvm_default`; `qubes-core-admin/templates/libvirt/xen.xml` does not enable it); guest cannot enable it.
  - `CONFIG_DEBUG`: Qubes default OFF (`# CONFIG_DEBUG is not set` in `xen/.config`); guest cannot change it.

- **Ratings**:
  - `defect: medium` — guest-triggerable `ASSERT_UNREACHABLE()` on debug builds whenever `MOVDIRI` is exposed, and broken 16-bit `MOVDIRI` emulation on release builds.
  - `trigger under Qubes defaults: low` — `MOVDIRI` is off by default in Xen's HVM default policy and Qubes runs release builds (`# CONFIG_DEBUG is not set`).
