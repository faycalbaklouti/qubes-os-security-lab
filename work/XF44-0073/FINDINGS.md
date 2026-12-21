# Findings for X44-0073 (`xen/arch/x86/x86_emulate/decode.c:1-999`, tree `r44`)

## LEAD X44-0073-01 | xen/arch/x86/x86_emulate/decode.c:783 | NULL `ctxt->cpuid` dereference in `decode_twobyte()` (and missing validation in `x86_decode_insn()`) via `pv_emulate_sw_interrupt()` (XSA-551, unpatched in r44/r43)

- **Path from attacker to line:**
  1. A PV64 guest (under Qubes OS defaults, any HVM qube's PV64 Linux stub domain) executes `INT $vec` on a vector permitted by `permit_softint()` (`xen/arch/x86/include/asm/regs.h:18-19`: `dpl >= (guest_kernel_mode ? 1 : 3)`), from a 64-bit address `%rip >= 4 GiB`, with the 4-byte sequence `F0 0F 20 C0` (`LOCK MOV %cr0, %rax`) mapped at `(uint32_t)%rip`.
  2. On non-FRED hosts, Xen's IDT entries have `DPL=0` for software interrupt vectors other than `#BP`/`#OF`/`0x82`, so hardware raises `#GP` with `regs->error_code = (vec << 3) | X86_XEC_IDT` (`X86_XEC_EXT` clear).
  3. `do_general_protection()` (`xen/arch/x86/traps.c:1441-1451`) checks `regs->error_code & X86_XEC_IDT` and `permit_softint(TI_GET_DPL(ti), v, regs)`, then calls `pv_emulate_sw_interrupt(regs)` (`xen/arch/x86/traps.c:1449`).
  4. `pv_emulate_sw_interrupt()` (`xen/arch/x86/pv/emul-priv-op.c:1441-1460`) initializes `ctxt` with only `.ctxt.regs = regs` and `.ctxt.lma = !is_pv_32bit_domain(currd)`, leaving `ctxt.ctxt.cpu_policy == NULL` (`ctxt.ctxt.cpuid == NULL`) and `ctxt.ctxt.addr_size == 0`. `pv_emul_read_descriptor()` (`xen/arch/x86/pv/emulate.c:68-72`) sets `ctxt.cs.base = 0UL` and `ctxt.cs.limit = ~0UL` for a 64-bit code segment (`_SEGMENT_L`), then `pv_emulate_sw_interrupt()` calls `x86_decode_insn(&ctxt.ctxt, insn_fetch)` (`xen/arch/x86/pv/emul-priv-op.c:1460`).
  5. `x86_decode_insn()` (`xen/arch/x86/x86_emulate/decode.c:22-58`) does not validate `ctxt->cpu_policy` or `ctxt->addr_size` and calls `x86emul_decode(s, ctxt, &ops)` (`decode.c:38`).
  6. `x86emul_decode()` (`decode.c:1021-1022`) computes `s->op_bytes = def_op_bytes = ad_bytes = def_ad_bytes = ctxt->addr_size / 8 = 0`, then fetches bytes via `insn_fetch()` (`xen/arch/x86/pv/emul-priv-op.c:1307-1325`) -> `pv_emul_virt_to_linear()` (`emul-priv-op.c:589-604`). Because `ctxt->addr_size < 64` (`0 < 64`) while `limit == ~0UL`, `pv_emul_virt_to_linear()` skips the segment limit failure and truncates `*addr = (uint32_t)*addr`, reading `F0 0F 20 C0` from `(uint32_t)%rip` instead of `%rip`.
  7. `x86emul_decode()` parses `0xF0` (`s->lock_prefix = true`, `decode.c:1058`), `0x0F 0x20` (`s->ext = ext_0f`, `twobyte_table[0x20].desc` has `ModRM`, `decode.c:1089`), `0xC0` (`s->modrm_mod = 3`, `s->ea.type = OP_REG`, `decode.c:1350,1624`), and calls `decode_twobyte(s, ctxt, ops)` (`decode.c:1791`).
  8. `decode_twobyte()` (`decode.c:782-787`) executes `vcpu_has_cr8_legacy()`, which dereferences `ctxt->cpuid->extd.cr8_legacy` with `ctxt->cpuid == NULL`.

- **What the attacker controls and what goes wrong:**
  - Quoted code at `xen/arch/x86/pv/emul-priv-op.c:1445-1460`:
    ```c
    struct priv_op_ctxt ctxt = {
        .ctxt.regs = regs,
        .ctxt.lma = !is_pv_32bit_domain(currd),
    };
    ...
    state = x86_decode_insn(&ctxt.ctxt, insn_fetch);
    ```
  - Quoted code at `xen/arch/x86/x86_emulate/decode.c:36-38` (`x86_decode_insn`) and `decode.c:782-787` (`decode_twobyte`):
    ```c
    init_context(ctxt);
    rc = x86emul_decode(s, ctxt, &ops);
    ```
    ```c
    case 0x20: case 0x22: /* mov to/from cr */
        if ( s->lock_prefix && vcpu_has_cr8_legacy() )
        {
            s->modrm_reg += 8;
            s->lock_prefix = false;
        }
    ```
  - The attacker controls `%rip`, the trap table DPL (from PV guest kernel via `HYPERVISOR_set_trap_table`), and the bytes mapped at `(uint32_t)%rip`.
  - Consequences:
    - `shown`: Ring-0 NULL pointer dereference of `ctxt->cpuid` (`ctxt->cpu_policy`) in `decode_twobyte()` at `decode.c:783`, causing an immediate fatal page fault and Xen host panic (full host DoS) on any SMAP-enabled CPU. (Without SMAP, Xen reads from guest VA 0 + `offsetof(struct cpu_policy, extd)`.)
    - `shown`: Because `addr_size == 0` causes 32-bit `%rip` truncation in `pv_emul_virt_to_linear()` (`emul-priv-op.c:599-603`) against `limit = ~0UL`, arbitrary instruction bytes reach `decode_twobyte()` deterministically on a single-vCPU PV64 guest (such as a Qubes stubdom with `max_vcpus = 1`), without any concurrent vCPU race.
    - `shown`: If `addr_size` were set to 64 while `cpu_policy` remained `NULL`, `decode_onebyte:707,715` and `decode_twobyte:848` (`amd_like(ctxt)` -> `ctxt->cpu_policy->x86_vendor`) would also dereference `NULL`.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires code execution in a PV64 domain (in Qubes OS defaults, every HVM qube runs a PV64 Linux stub domain with `max_vcpus = 1`), non-FRED host delivery (`opt_fred == 0`), and a guest-permitted software interrupt vector (any non-fastpath vector registered via `HYPERVISOR_set_trap_table` by a compromised stubdom kernel). XSM is off by default (`# CONFIG_XSM is not set`), and no XSM hook gates software interrupt `#GP` handling.
  - Could not establish from source alone whether the stock Qubes Linux stubdom userspace alone (without stubdom kernel compromise) has a non-`0x80` DPL=3 vector registered in `trap_ctxt[]` that bypasses Xen's `0x80` fastpath; under the threat model, the PV64 stub domain itself is untrusted (a compromised stubdom kernel can register any vector).

- **Decisive observation for a lab test:**
  - On a live Qubes host running unpatched `r44` or `r43`, a single-vCPU PV64 domain executing `INT $vec` (for a guest-registered trap vector with DPL >= 1) from a virtual address above 4 GiB whose lower 32 bits map `F0 0F 20 C0` immediately triggers a Xen hypervisor fatal page fault at `decode_twobyte` (dereferencing a near-NULL offset corresponding to `offsetof(struct cpu_policy, extd)`) and panics the host.

- **Duplicate search:**
  - Upstream `git log -L 1441,1477:xen/arch/x86/pv/emul-priv-op.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): only shows introducing commit `a934a600c4` (`xsa551` not yet merged into `dev-qubes`).
  - `xsa-history.tsv`: explicitly lists `xen/arch/x86/x86_emulate/decode.c` under **`XSA-551`** (`CVE-2026-142568`, upstream commit `2bd1a40c2a34`, published 2026-12-11, fixing `pv_emulate_sw_interrupt`, `pv_emulate_gate_op`, `pv_emulate_privileged_op`, `pv_ro_page_fault`, and adding `ASSERT(ctxt->addr_size ...)` / `ASSERT(ctxt->cpu_policy)` in `x86emul_decode()`).
  - Tracker grep (`/srv/qubes-lab/tracker`): already tracked as `11327-05` / `#11327` (`patches/verified/xen-qemu/11327-05-xen-419-pv-sw-interrupt-addr-size.patch`, `work/E-lab-freshness/xsa/xsa551-4.20.patch`, `work/EXP-U24/evidence/aws2/xsa/files/xsa551.patch`). **However, `XSA-551` is still absent from Qubes `r44` (`xen-4.22.0-1`) and `r43` (`xen-4.19.6-9`).**

- **r43 comparison:**
  - `r43` has the exact same unpatched code in `xen/arch/x86/pv/emul-priv-op.c:1414-1449`, `xen/arch/x86/x86_emulate/decode.c:22-58`, and `decode.c:778-789`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:x86_decode_insn`: top hits were `x86_emulate`, `x86emul_decode`, `pv/emul-priv-op.c:insn_fetch`, `hvm_emulate_one_insn`, `x86_emulate_wrapper`, `hvm_emulate_init_per_insn`, `decode_onebyte`, `decode_twobyte`, `hvmemul_insn_fetch`.
  - `xenidx.py query --tree r44 "caller of x86_decode_insn or x86_emulate without setting cpu_policy or addr_size"`: returned `x86_decode_insn`, `x86_emulate`, `hvm_emulate_one_insn`, `x86emul_decode`, `hvm_emulate_init_per_insn`, `decode_0f38`, `decode_twobyte`, `decode_onebyte`, `x86_emulate_wrapper`, `svm_get_insn_len`.
  - Checked every direct caller of `x86_decode_insn()` and `x86_emulate()` in `r44`:
    - `xen/arch/x86/pv/emul-gate-op.c:167,205` (`pv_emulate_gate_op`): **same NULL `cpu_policy` bug** (not built under Qubes `CONFIG_PV32=n`, also fixed by XSA-551).
    - `xen/arch/x86/pv/ro-page-fault.c:415-430` (`pv_ro_page_fault`): sets `cpu_policy`, assumes 64-bit `addr_size` for PV64 (fixed by XSA-551).
    - `xen/arch/x86/pv/emul-priv-op.c:1360-1393` (`pv_emulate_privileged_op`): sets both `cpu_policy` and `addr_size`.
    - `xen/arch/x86/hvm/emulate.c:2928-2967` (`hvm_emulate_init_once` / `hvm_emulate_init_per_insn`, used by `svm_get_insn_len`, `svm_get_task_switch_insn_len`, and `hvm_emulate_one`): sets both `cpu_policy` and `addr_size`.
    - `xen/arch/x86/mm/shadow/multi.c:2719,2812`: not built (`# CONFIG_SHADOW_PAGING is not set`).

- **Optional features / modes / Qubes defaults:**
  - PV64 stub domain for HVM qubes: enabled by default in `qubes-core-admin/templates/libvirt/xen.xml:187-200` (`type="stubdom-linux"`) and `tools/libs/light/libxl_dm.c:2070,2082,2085` (`LIBXL_DOMAIN_TYPE_PV`, `max_vcpus = 1`); guest cannot change domain type.
  - `CONFIG_PV=y` (`xen/.config`), `CONFIG_PV32` off (`# CONFIG_PV32 is not set`), `CONFIG_XSM` off (`# CONFIG_XSM is not set`).
  - `opt_fred`: defaults to `-1` (`xen/arch/x86/traps-setup.c:25`), resolved to `(boot_cpu_data.x86_vendor == X86_VENDOR_AMD) && !pv_shim` only when `cpu_has_fred` is true (`traps-setup.c:389-395`), i.e., off on all current Intel and non-FRED AMD hardware; guest cannot change it.

- **Ratings:**
  - `defect: high` — Unpatched ring-0 NULL pointer dereference crashing the Xen hypervisor (known upstream as XSA-551 / CVE-2026-142568, missing in Qubes `r44` and `r43`).
  - `trigger under Qubes defaults: high` — Deterministically reachable on a single-vCPU PV64 Linux stub domain (present for every HVM qube such as `sys-net`/`sys-usb` under Qubes defaults) with no race condition; duplicate of XSA-551 pending Qubes Xen update.

---

## LEAD X44-0073-02 | xen/arch/x86/x86_emulate/decode.c:926 | `decode_0f38()` sets `ByteOp` on `F2 0F 38 F0` (`crc32b`) without setting `s->op_bytes = 1` or recomputing `dst.reg`, causing misaligned 8-byte out-of-field writes across `struct cpu_user_regs` and dead `crc32b` emulation

- **Path from attacker to line:**
  1. Any HVM or PVH qube on an SSE4.2-capable CPU executes `F2 0F 38 F0 20` (`crc32b (%rax), %esp`, or any ModRM with `modrm_reg` in `{4,5,6,7}` = `%esp/%ebp/%esi/%edi` and no REX prefix) where the memory operand points to an emulated MMIO address (e.g. LAPIC `0xfee00000`, IOAPIC, or device MMIO).
  2. EPT/NPT MMIO VM exit invokes `hvm_emulate_one_mmio()` -> `hvm_emulate_one()` -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1256`).
  3. `x86_emulate()` calls `x86emul_decode(&state, ctxt, ops)` (`x86_emulate.c:1288`).
  4. `x86emul_decode()` parses `0xF2` (`s->vex.pfx = vex_f2`, `decode.c:1061`), `0x0F 0x38 0xF0` (`ext0f38_table[0xf0]` at `decode.c:445` has `{ .two_op = 1 }` -> `d = DstReg | SrcMem | Mov`, `s->simd_size = simd_none`), leaves `s->op_bytes = 4` (or `2` with `0x66`, `8` with `REX.W`), and calls `decode_0f38(s, ctxt, ops)` (`decode.c:1795`).
  5. `decode_0f38()` (`decode.c:925-929`) sets `s->desc |= ByteOp` for `vex_f2` without setting `s->op_bytes = 1`.
  6. Back in `x86_emulate()`:
     - `case SrcMem:` (`x86_emulate.c:1353`) reads 1 byte (`ea.bytes = 1`) from guest MMIO into `src.val`.
     - `case DstReg:` (`x86_emulate.c:1440-1445`) sees `d & ByteOp` is true and `!rex_prefix && !vex.opcx` is true, so `_decode_gpr(&_regs, modrm_reg, true)` (`x86_emulate.c:1119-1145`) maps `modrm_reg` `4,5,6,7` to `&_regs.ah`, `&_regs.ch`, `&_regs.dh`, `&_regs.bh` (byte offset `+1` inside `rax`, `rcx`, `rdx`, `rbx`), and reads only 1 byte (`*(uint8_t *)dst.reg`) into `dst.val`.
     - `case X86EMUL_OPC_F2(0x0f38, 0xf0):` (`x86_emulate.c:6864-6891`) sets `dst.bytes = rex_prefix & REX_W ? 8 : 4` WITHOUT recomputing `dst.reg = decode_gpr(&_regs, modrm_reg)` or reloading 32-bit `dst.val`, and dispatches on `switch (op_bytes)` where `op_bytes` is `4` (or `2`/`8`), never `1` (`case 1: crc32b` is unreachable).
     - Writeback (`x86_emulate.c:8308-8314`) executes `*dst.reg = (uint32_t)dst.val;` — an 8-byte (`unsigned long`) misaligned store to `&_regs.{a,c,d,b}h`.

- **What the attacker controls and what goes wrong:**
  - Quoted code at `xen/arch/x86/x86_emulate/decode.c:925-929` (`decode_0f38`):
    ```c
    case 0xf0: /* movbe / crc32 */
        s->desc |= s->vex.pfx == vex_f2 ? ByteOp : Mov;
        if ( s->vex.pfx >= vex_f3 )
            ctxt->opcode |= MASK_INSR(s->vex.pfx, X86EMUL_OPC_PFX_MASK);
        break;
    ```
  - Quoted code at `xen/arch/x86/x86_emulate/x86_emulate.c:1440-1445`, `6864-6885`, and `8308-8314`:
    ```c
        if ( d & ByteOp )
        {
            dst.reg = _decode_gpr(&_regs, modrm_reg, !rex_prefix && !vex.opcx);
            dst.val = *(uint8_t *)dst.reg;
            dst.bytes = 1;
        }
    ```
    ```c
    case X86EMUL_OPC_F2(0x0f38, 0xf0): /* crc32 r/m8, r{32,64} */
    case X86EMUL_OPC_F2(0x0f38, 0xf1): /* crc32 r/m{16,32,64}, r{32,64} */
        host_and_vcpu_must_have(sse4_2);
        dst.bytes = rex_prefix & REX_W ? 8 : 4;
        switch ( op_bytes )
        {
        case 1:
            asm ( "crc32b %1,%k0" : "+r" (dst.val)
                                  : "qm" (*(uint8_t *)&src.val) );
            break;
    ```
    ```c
        case 4: *dst.reg = (uint32_t)dst.val; break; /* 64b: zero-ext */
    ```
  - Compare `movzx rm8, r` (`x86_emulate.c:5247-5252`) and `movsx rm8, r` (`x86_emulate.c:5306-5311`), which are the only other `ByteOp | DstReg` instructions with a non-byte destination register and both explicitly recompute `dst.reg = decode_gpr(&_regs, modrm_reg)`.
  - Consequences:
    - `shown`: When `modrm_reg` is `4..7` (`%esp`/`%ebp`/`%esi`/`%edi`) without a REX prefix, writeback performs a misaligned 8-byte (`unsigned long *`) store at `offsetof(struct cpu_user_regs, {a,c,d,b}h)` (offset `8n + 1`), which is undefined behavior in C and overflows by 1 byte out of the target `uint64_t` union into the next adjacent GPR in `_regs` (`rax` -> `rcx` byte 0, `rcx` -> `rdx` byte 0, `rdx` -> `rsi` byte 0, `rbx` -> `r11` byte 0), corrupting two unrelated guest GPRs while leaving the intended destination register untouched. (All four adjacent fields in `xen/arch/x86/include/asm/cpu-user-regs.h:19-28` are other guest GPRs, so Xen hypervisor stack/control fields outside `_regs` are not overwritten on x86-64.)
    - `shown`: `decode_0f38()` never sets `s->op_bytes = 1` for `F2 0F 38 F0`, so `case 1: crc32b` at `x86_emulate.c:6870` is completely unreachable dead code; emulated `crc32b` executes `crc32l` (default), `crc32w` (with `0x66`), or `crc32q` (with `REX.W`) on a zero-padded 1-byte source operand, AND truncates the incoming 32-bit CRC32 accumulator to 8 bits (`*(uint8_t *)dst.reg`) for every register encoding.

- **Preconditions under Qubes defaults and unknowns:**
  - Any HVM or PVH qube on any x86-64 CPU with SSE4.2 (`vcpu_has_sse4_2()`). Requires only an emulated MMIO read via `crc32b (mem), r32` (no FEP, no nested virt, no special Xen flags). XSM is irrelevant (normal HVM/PVH MMIO emulation).
  - Production Qubes Xen is built without UBSan and with `RFLAGS.AC=0` in hypervisor mode, so the unaligned 8-byte store succeeds on x86-64 without faulting Xen; no host-crash or cross-domain impact was established (guest-local GPR corruption and hypervisor C UB only).

- **Decisive observation for a lab test:**
  - In an HVM or PVH guest (or Xen's `test_x86_emulator` harness with SSE4.2), initialize `%rax`, `%rcx`, and `%esp` to distinct non-zero 64-bit patterns and execute `F2 0F 38 F0 20` (`crc32b (%rax), %esp`) with `%rax` pointing to an emulated MMIO byte (e.g. LAPIC). Observe that `%esp` is unchanged, bytes 1..7 of `%rax` are overwritten with the wrong (`crc32l`) result, and byte 0 of `%rcx` (`%cl`) is overwritten with `0x00` (and under UBSan, an immediate misaligned `unsigned long` store trap at `x86_emulate.c:8312`).

- **Duplicate search:**
  - Upstream `git blame` / `git log -L 925,936:xen/arch/x86/x86_emulate/decode.c` and `x86_emulate.c:6928-6955` in `/srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): **unfixed**; unchanged since `19394031049` (2023-04-03).
  - `xsa-history.tsv`: no XSA covers `crc32b` / `decode_0f38:926`.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for `crc32b` / `0x0f38, 0xf0` / `decode_0f38` bug (only fuzz coverage logs listing `NEW_FUNC: decode_0f38`).

- **r43 comparison:**
  - `r43` has the exact same code at `xen/arch/x86/x86_emulate/decode.c:929-933` and `xen/arch/x86/x86_emulate/x86_emulate.c:6969-6995`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:decode_0f38`: checked `decode_0f3a`, `x86emul_decode`, `decode_twobyte`, `x86_emulate`, `decode_onebyte`, `x86_decode_insn`, `x86emul_0fae`, `decode_disp8scale`, `decode_vmx_inst`.
  - `xenidx.py query --tree r44 "ByteOp DstReg _decode_gpr recompute dst.reg high byte register AH BH CH DH"`: returned `_decode_gpr`, `decode_gpr`, `decode_vex_gpr`, `decode_onebyte`, `decode_0f3a`, `x86_emulate`, `vvmx.c:reg_read`, `decode_0f38`, `decode_twobyte`, `vvmx.c:reg_write`.
  - Audited every `ByteOp` entry in `decode.c` (`opcode_table`, `twobyte_table`, `decode_onebyte`, `decode_0f38`, `decode_0f3a`):
    - `0x0f 0xb6` (`movzx rm8, r`) and `0x0f 0xbe` (`movsx rm8, r`): properly recompute `dst.reg = decode_gpr(&_regs, modrm_reg)` at `x86_emulate.c:5249,5308`.
    - `decode_0f3a:984` (`pinsrb`): uses `DstImplicit | SrcMem | ByteOp`, not `DstReg`; safe.
    - All 1-byte `ByteOp | DstReg` entries (`0x02, 0x0a, ... , 0x8a, 0xb0..0xb7`) genuinely have 8-bit destination registers; safe.
    - `vvmx.c:reg_read`/`reg_write`: use `decode_gpr` (never `_decode_gpr`); safe.
    - Related bug in `x86_emulate.c:1451` (outside this chunk): for `66 F2 0F 38 F1` (`crc32w r/m16, r32`), `op_bytes == 2` loads only `*(uint16_t *)dst.reg` into `dst.val` instead of the full 32-bit accumulator.

- **Optional features / modes / Qubes defaults:**
  - `SSE4_2`: marked `/*A` (default-exposed to all PV/HVM/PVH guests whenever host supports it) in `xen/include/public/arch-x86/cpufeatureset.h:132`, and Qubes HVM/PVH domains use `<cpu mode='host-passthrough'>` in `qubes-core-admin/templates/libvirt/xen.xml:24-33` (only `vmx` and `svm` disabled); guest cannot enable it if host lacks SSE4.2, but all Qubes-supported modern x86-64 CPUs have SSE4.2.
  - Emulated MMIO (e.g. vLAPIC): always present for every HVM and PVH qube by default in Xen/Qubes.

- **Ratings:**
  - `defect: high` — Unaligned 8-byte out-of-field store across `struct cpu_user_regs` fields (C UB) corrupting adjacent guest GPRs, plus completely broken `crc32b` emulation (`case 1` dead code); unfixed in upstream Xen 4.23-unstable, `r44`, and `r43`.
  - `trigger under Qubes defaults: high` — Any HVM or PVH qube triggers it directly via an emulated MMIO read on any SSE4.2-capable host; security severity is limited because all 4 adjacent fields in `struct cpu_user_regs` are other guest GPRs rather than hypervisor control data.

---

## LEAD X44-0073-03 | xen/arch/x86/x86_emulate/decode.c:826 | Missing `!s->vex.pfx` guard on `decode_twobyte()` `case 0xae:` breaks 64-bit `WRFSBASE`/`WRGSBASE` emulation and clobbers the source GPR on `WRGSBASE`

- **Path from attacker to line:**
  1. An HVM/PVH guest in 64-bit mode with `CR4.FSGSBASE` enabled executes `F3 48 0F AE D0` (`WRFSBASE %rax`), `F3 48 0F AE D8` (`WRGSBASE %rax`), or `F3 0F AE D8` (`WRGSBASE %eax`) on any path that invokes `x86_emulate()` (`x86_emulate.c:1256`).
  2. `x86emul_decode()` parses `0xF3` (`s->vex.pfx = vex_f3`, `decode.c:1064`), `0x48` (`s->rex_prefix = 0x48`, `s->op_bytes = 8`, `decode.c:1069,1081`), `0x0F 0xAE` (`twobyte_table[0xae] = { ImplicitOps|ModRM }`), ModRM `0xd0` (`mod=3, reg=2, rm=0`) or `0xd8` (`mod=3, reg=3, rm=0`, `s->ea.type = OP_REG`), and calls `decode_twobyte()` (`decode.c:1791`).
  3. `decode_twobyte()` (`decode.c:826-842`) enters `case 0xae:`, sets `ctxt->opcode |= X86EMUL_OPC_F3(0, 0)`, and falls through unconditionally into `case X86EMUL_OPC_VEX(0, 0xae):` without checking `!s->vex.pfx`.
  4. For `modrm_reg == 2` (`WRFSBASE`), lines 832-835 overwrite `s->desc = DstImplicit | SrcMem | Mov` and `s->op_bytes = 4`. For `modrm_reg == 3` (`WRGSBASE`), lines 837-840 overwrite `s->desc = DstMem | SrcImplicit | Mov` and `s->op_bytes = 4`.
  5. In `x86_emulate.c:1497-1508`, for `WRGSBASE` (`DstMem`), `dst = ea` sets `dst.type = OP_REG`, `dst.bytes = 4`, `dst.reg = &_regs.rax`, `dst.val = *(uint32_t *)dst.reg`.
  6. `x86emul_0fae()` (`xen/arch/x86/x86_emulate/0fae.c:164-202`) handles `F3 0F AE`: at line 190 `if ( s->op_bytes == 8 )` is always false because `decode_twobyte()` clobbered `s->op_bytes` to `4`, so it executes `sreg.base = (uint32_t)*dst->reg` and skips `!is_canonical_address(sreg.base)`. It also never clears `dst->type`.
  7. `x86_emulate.c:8304-8315` writes back `dst`: `*dst.reg = (uint32_t)dst.val;`, zeroing the upper 32 bits of the guest's source GPR on `WRGSBASE`.

- **What the attacker controls and what goes wrong:**
  - Quoted code at `xen/arch/x86/x86_emulate/decode.c:826-842` (`decode_twobyte`):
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
  - Quoted code at `xen/arch/x86/x86_emulate/0fae.c:187-197`:
    ```c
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
    ```
  - Consequences:
    - `shown`: `0fae.c:190-195` (`s->op_bytes == 8`) is completely unreachable for both `WRFSBASE r64` and `WRGSBASE r64`; 64-bit FS/GS base writes are silently truncated to 32 bits and non-canonical 64-bit inputs fail to raise `#GP(0)`.
    - `shown`: Both `WRGSBASE r64` and `WRGSBASE r32` zero the upper 32 bits of the guest's source GPR during `x86_emulate.c:8312` writeback (`*dst.reg = (uint32_t)dst.val`), whereas architecturally `WRGSBASE` never modifies its source register.
    - `shown`: Invalid memory-operand encodings `F3/66/F2 0F AE /2 (mem)` execute a 4-byte guest memory read (`SrcMem`) before `0fae.c` checks `modrm_mod != 3` or raises `#UD` (wrong exception priority), and `F3/66/F2 0F AE /3 (mem)` falsely cause `x86_insn_is_mem_write()` (`util.c:218`) to return `true`.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires `x86_emulate()` to be invoked on a `WRFSBASE`/`WRGSBASE` instruction, plus `vcpu_has_fsgsbase()` and `CR4.FSGSBASE = 1` in 64-bit mode.
  - Under Qubes OS defaults, `CONFIG_HVM_FEP` is disabled (`# CONFIG_HVM_FEP is not set` in `xen/.config`) and VM introspection/mem_access is not enabled. Because `WRFSBASE`/`WRGSBASE` are register-only (`mod=3`), normal HVM/PVH execution runs them natively in hardware without VM-exiting to `x86_emulate()`. Could not identify any unprivileged path under Qubes defaults that forces `x86_emulate()` to emulate a register-only `WRFSBASE`/`WRGSBASE` instruction (only guest-local state would be affected even if reached).

- **Decisive observation for a lab test:**
  - In `tools/tests/x86_emulator` (or an HVM guest with `hvm_fep` enabled and `CR4.FSGSBASE=1`), set `%rax = 0x00007fff12345678` (valid canonical 64-bit address) and emulate `F3 48 0F AE D8` (`WRGSBASE %rax`) and `F3 48 0F AE D0` (`WRFSBASE %rax`). Observe `GS.base` / `FS.base` written as `0x0000000012345678` (upper 32 bits lost) and `%rax` corrupted from `0x00007fff12345678` to `0x0000000012345678` on `WRGSBASE`; with a non-canonical `%rax = 0x123456789abcdef0`, observe `X86EMUL_OKAY` instead of `#GP(0)`.

- **Duplicate search:**
  - Upstream `git blame` / `git log -L 826,842:xen/arch/x86/x86_emulate/decode.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): **unfixed**; unchanged since `19394031049` (2023-04-03).
  - `xsa-history.tsv`: no XSA covers `decode_twobyte` `0xae` / `WRFSBASE` / `WRGSBASE`.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for `wrfsbase`/`wrgsbase` emulator bugs.

- **r43 comparison:**
  - `r43` has the exact same code at `xen/arch/x86/x86_emulate/decode.c:822-838` and `xen/arch/x86/x86_emulate/0fae.c:164-202`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:decode_twobyte` and `xenidx.py query --tree r44 "opcode decode switch case fallthrough overwriting s->op_bytes or s->desc without checking vex.pfx"`: checked all fallthrough cases in `decode_onebyte`, `decode_twobyte`, `decode_0f38`, `decode_0f3a`:
    - `decode_twobyte:801-812` (`0x7e`): guarded by `if ( s->vex.pfx == vex_f3 )`; clean.
    - `decode_twobyte:871-882` (`0xf0`): guarded by `if ( s->vex.pfx == vex_f2 )`; clean.
    - `decode_twobyte:863-869` (`0xc4` `pinsrw`): falls through without checking `vex.pfx`, causing invalid `F2/F3 0F C4 (mem)` to read 2 bytes (`SrcMem16`) before returning `UNIMPLEMENTED` (minor fault-ordering quirk only; valid `0F C4` and `66 0F C4` both want `SrcMem16`).
    - `decode_twobyte:748-754` (`0x00 /6` `LKGS`): sets `SrcMem16` in 64-bit mode even without `F2` prefix (minor `#PF`-vs-`#UD` ordering quirk on invalid memory operand).

- **Optional features / modes / Qubes defaults:**
  - `FSGSBASE`: default-exposed (`/*A`) in `xen/include/public/arch-x86/cpufeatureset.h:188` and `qubes-core-admin/templates/libvirt/xen.xml:24` (`host-passthrough`); guest kernel can set `CR4.FSGSBASE`.
  - `CONFIG_HVM_FEP`: off in Qubes (`# CONFIG_HVM_FEP is not set` in `xen/.config`); guest cannot enable it.

- **Ratings:**
  - `defect: high` — Emulation of 64-bit `WRFSBASE` and `WRGSBASE` is completely broken (truncates base to 32 bits, skips canonical `#GP` check, and `WRGSBASE` corrupts the guest source GPR); unfixed in upstream Xen 4.23-unstable, `r44`, and `r43`.
  - `trigger under Qubes defaults: low` — Register-only `WRFSBASE`/`WRGSBASE` executes natively without trapping to `x86_emulate()` under Qubes defaults (`CONFIG_HVM_FEP` off), and impact is guest-local only.

---

## LEAD X44-0073-04 | xen/arch/x86/x86_emulate/decode.c:783 | `CR8_LEGACY` (`LOCK MOV CR`) unconditionally adds 8 to `s->modrm_reg` instead of requiring `s->modrm_reg == 0`

- **Path from attacker to line:**
  1. An HVM/PVH or PV guest on an AMD/Hygon host with `CR8_LEGACY` exposed executes `LOCK MOV CRn, reg` (`F0 0F 20` / `F0 0F 22`) with `modrm_reg != 0` (e.g., `CR1..CR7`, or `REX.R` + `CR0` where `s->modrm_reg == 8` from `decode.c:1286`), trapping into `x86_emulate()` (e.g., CR access intercept on HVM or `#GP` -> `pv_emulate_privileged_op()` on PV64).
  2. `x86emul_decode()` sets `s->lock_prefix = true`, `s->modrm_reg = ((s->rex_prefix & 4) << 1) | ((s->modrm & 0x38) >> 3)`, and calls `decode_twobyte()` (`decode.c:1791`).
  3. `decode_twobyte()` (`decode.c:782-793`) checks `if ( s->lock_prefix && vcpu_has_cr8_legacy() )` without verifying `s->modrm_reg == 0`.

- **What the attacker controls and what goes wrong:**
  - Quoted code at `xen/arch/x86/x86_emulate/decode.c:782-793`:
    ```c
    case 0x20: case 0x22: /* mov to/from cr */
        if ( s->lock_prefix && vcpu_has_cr8_legacy() )
        {
            s->modrm_reg += 8;
            s->lock_prefix = false;
        }
        /* fall through */
    case 0x21: case 0x23: /* mov to/from dr */
        ASSERT(s->ea.type == OP_REG); /* Early operand adjustment ensures this. */
        generate_exception_if(s->lock_prefix, X86_EXC_UD);
        s->op_bytes = mode_64bit() ? 8 : 4;
        break;
    ```
  - Consequences:
    - `shown`: When `s->modrm_reg` is `1..7` or `8..15` (with `REX.R`), `s->modrm_reg += 8` produces CR index `9..23` and clears `s->lock_prefix = false`, bypassing `generate_exception_if(s->lock_prefix, X86_EXC_UD)` at line 791.
    - `shown`: `x86_emulate.c:3565,3573` then calls `ops->read_cr(modrm_reg, ...)` / `ops->write_cr(modrm_reg, ...)` with `reg` in `9..23`. Both `hvmemul_read_cr`/`hvmemul_write_cr` (`hvm/emulate.c:2303-2381`) and PV `read_cr`/`write_cr` (`pv/emul-priv-op.c:753-850`) use `switch (reg)` with `default: return X86EMUL_UNHANDLEABLE`, so there is NO out-of-bounds array access in Xen; instead, emulation returns `X86EMUL_UNHANDLEABLE` rather than architectural `#UD`.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires an AMD/Hygon host exposing `CR8_LEGACY` (`vcpu_has_cr8_legacy()` true) and an emulated `LOCK MOV CR` exit (e.g. `F0 44 0F 20 C0` or `F0 0F 20 C8`). On Intel hosts `vcpu_has_cr8_legacy()` is false. Impact is guest-local only (wrong emulation error vs `#UD`).

- **Decisive observation for a lab test:**
  - On an AMD host (`vcpu_has_cr8_legacy() == true`), emulate `F0 44 0F 20 C0` (`LOCK` + `REX.R` + `MOV %cr8, %rax`) or `F0 0F 20 C8` (`LOCK MOV %cr1, %rax`); observe `x86_emulate()` returning `X86EMUL_UNHANDLEABLE` (passing `reg=16` or `reg=9` to `ops->read_cr`) instead of injecting `X86_EXC_UD`.

- **Duplicate search:**
  - Upstream `git blame` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): **already fixed upstream** by commit `7d48ef45b6df` (*"x86/emul: Adjust handling of CR8_LEGACY"*, checking `s->modrm_reg == 0` and setting `s->modrm_reg = 8`), after Xen 4.22.0. Still present in `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: not an XSA and not tracked as a separate issue.

- **r43 comparison:**
  - `r43` has the exact same unfixed code at `xen/arch/x86/x86_emulate/decode.c:778-789`.

- **Variants:**
  - Checked `0x21`/`0x23` (`mov dr`, lines 789-793): does not clear `s->lock_prefix`, always injects `#UD` on `LOCK`.
  - Checked `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:decode_twobyte`: no other instruction modifies `s->modrm_reg` in `decode.c`.

- **Optional features / modes / Qubes defaults:**
  - `CR8_LEGACY`: `xen/include/public/arch-x86/cpufeatureset.h:161` (`/*S`), exposed on AMD/Hygon hosts (`qubes-core-admin/templates/libvirt/xen.xml:24` `host-passthrough`); guest cannot enable it on Intel hosts.

- **Ratings:**
  - `defect: medium` — Incorrect `CR8_LEGACY` decode produces CR indices 9..23 and `X86EMUL_UNHANDLEABLE` instead of `#UD`; no Xen memory corruption; already fixed upstream in `7d48ef45b6df`.
  - `trigger under Qubes defaults: low` — AMD/Hygon hosts only, and causes no host crash or isolation breach (guest-local emulation failure only).

---

## LEAD X44-0073-05 | xen/arch/x86/x86_emulate/decode.c:48 | Debug-build `s->caller` leak check in `x86_decode_insn()` is dead code because `x86emul_decode()` zeroes `*s` first

- **Path from attacker to line:**
  1. Any debug-build (`!defined(NDEBUG)`) call to `x86_decode_insn()` (`decode.c:22-58`), e.g. from `svm_get_insn_len()`, `svm_get_task_switch_insn_len()`, or `pv_emulate_sw_interrupt()`.
  2. Line 38 calls `x86emul_decode(s, ctxt, &ops)` on the static per-CPU `struct x86_emulate_state *s = &this_cpu(state)`.
  3. `x86emul_decode()` executes `memset(s, 0, sizeof(*s))` (`decode.c:1015`), which zeroes `s->caller` (a field of `struct x86_emulate_state`, `private.h:344`).
  4. Control returns to `x86_decode_insn()` line 48, where `if ( s->caller )` is always false.

- **What the attacker controls and what goes wrong:**
  - Quoted code at `xen/arch/x86/x86_emulate/decode.c:28-55` (`x86_decode_insn`) and `decode.c:1015`:
    ```c
    static DEFINE_PER_CPU(struct x86_emulate_state, state);
    struct x86_emulate_state *s = &this_cpu(state);
    ...
    rc = x86emul_decode(s, ctxt, &ops);
    if ( unlikely(rc != X86EMUL_OKAY) )
        return ERR_PTR(-rc);

    #if defined(__XEN__) && !defined(NDEBUG)
    if ( s->caller )
    {
        printk(XENLOG_ERR "Unreleased emulation state acquired by %ps\n",
               s->caller);
        dump_execution_state();
    }
    s->caller = __builtin_return_address(0);
    #endif
    ```
    ```c
    memset(s, 0, sizeof(*s)); /* decode.c:1015 */
    ```
  - Consequences:
    - `shown`: In debug builds (`!defined(NDEBUG)`), the unreleased per-CPU state detector at lines 48-53 can never fire because `s->caller` was already zeroed at line 1015. (Checking `if ( s->caller )` before `x86emul_decode()` would fix it; all current built callers do release `state` properly.)
    - `shown`: Compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`).

- **Preconditions under Qubes defaults and unknowns:**
  - Requires a debug build of Xen (`CONFIG_DEBUG=y`, `!defined(NDEBUG)`), which is off under Qubes OS defaults (`# CONFIG_DEBUG is not set` in `xen/.config`). Not a security vulnerability.

- **Decisive observation for a lab test:**
  - In a debug Xen build, calling `x86_decode_insn()` twice in succession on the same pCPU without an intervening `x86_emulate_free_state()` prints no `"Unreleased emulation state acquired by ..."` warning because `x86emul_decode()` zeroes `s->caller` before line 48 tests it.

- **Duplicate search:**
  - Upstream `git blame` in `/srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): **unfixed**; unchanged since `19394031049` (2023-04-03).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: zero hits.

- **r43 comparison:**
  - `r43` has identical code at `xen/arch/x86/x86_emulate/decode.c:22-58` and `x86emul_decode()` `memset(s, 0, sizeof(*s))`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:x86_decode_insn`: checked `x86_emulate()` (`x86_emulate.c:1297-1303`), which sets and clears `state.caller` on a stack-local `state` around `ops->validate()` (unaffected); checked `util-xen.c:17-21` (`x86_emulate_free_state`), which calls `check_state(s)` and clears `s->caller = NULL`.

- **Optional features / modes / Qubes defaults:**
  - `CONFIG_DEBUG`: disabled in Qubes Xen (`# CONFIG_DEBUG is not set` in `xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: low` — Dead debug-only diagnostic check with no release-build effect and no missing `x86_emulate_free_state()` in current callers.
  - `trigger under Qubes defaults: low` — Compiled out in Qubes release hypervisor builds (`NDEBUG` defined).
