# Findings: X44-0078 (`xen/arch/x86/x86_emulate/x86_emulate.c:1236-8401`)

Note on `scope.tsv` reachability: `scope.tsv` lists `xen/arch/x86/x86_emulate/x86_emulate.c` as reached by HVM and PVH qubes. Direct callers also include PV64 stub domains and dom0 via `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1393`), `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287`), and `mmio_ro_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:408,412`), alongside `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`).

## LEAD X44-0078-01 | xen/arch/x86/x86_emulate/x86_emulate.c:7367 | vcvtps2ph omits get_fpu(), bypassing ops->get_fpu/CR0.TS/XCR0 checks and reaching unguarded stmxcsr/ldmxcsr

- Entry point and call chain:
  1. PV64 path (stub domain or multi-vCPU PV64 guest): write `#PF` on a read-only L1 page table -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:415,444`) -> `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:268,287`) -> `x86_emulate(ctxt, &ptwr_emulate_ops)` (`x86_emulate.c:1256`). `ptwr_emulate_ops.validate` is `pv_emul_is_mem_write()` (`ro-page-fault.c:18-23`), which calls `x86_insn_is_mem_write()` (`util.c:117-127`) and returns `true` because `0x0f3a 0x1d` has `DstMem` (`decode.c:479,1799`) and `modrm_mod != 3`. `ptwr_emulate_ops.get_fpu` is `NULL` (`ro-page-fault.c:259-265`).
  2. HVM/PVH path: EPT/NPT MMIO violation -> `hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2829`) -> `_hvm_emulate_one()` (`hvm/emulate.c:2731,2759`) -> `x86_emulate(&hvmemul_ctxt->ctxt, ops)` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_VEX_66(0x0f3a, 0x1d)` / `case X86EMUL_OPC_EVEX_66(0x0f3a, 0x1d)` (`x86_emulate.c:7292-7385`).
- What the attacker controls and what goes wrong:
  An untrusted guest controls the instruction bytes fetched by `x86emul_decode()`, its `CR0.TS` (for PV64 via `HYPERVISOR_fpu_taskswitch(1)` -> `do_fpu_taskswitch()` in `xen/arch/x86/pv/misc-hypercalls.c:33-41` and `i387.c:185-186`, which executes physical `stts()`), and its `XCR0` (loaded into physical hardware `XCR0` on context switch at `xen/arch/x86/domain.c:2130`). Unlike every other SIMD instruction in `x86_emulate()` and `0fae.c:86,96`, `vcvtps2ph` never calls `get_fpu(X86EMUL_FPU_ymm)` or `get_fpu(X86EMUL_FPU_zmm)`:
  ```c
  7292:     case X86EMUL_OPC_VEX_66(0x0f3a, 0x1d): /* vcvtps2ph $imm8,{x,y}mm,xmm/mem */
  7293:     case X86EMUL_OPC_EVEX_66(0x0f3a, 0x1d): /* vcvtps2ph $imm8,[xyz]mm,{x,y}mm/mem{k} */
  7294:     {
  7295:         uint32_t mxcsr;
  7296:
  7297:         fail_if(!ops->write);
  ...
  7366:         /* Latch MXCSR - we may need to restore it below. */
  7367:         invoke_stub("stmxcsr %[mxcsr]", "",
  7368:                     "=m" (*mmvalp), [mxcsr] "=m" (mxcsr) : "a" (mmvalp));
  ...
  7376:             if ( rc != X86EMUL_OKAY )
  7377:             {
  7378:                 asm volatile ( "ldmxcsr %0" :: "m" (mxcsr) );
  7379:                 goto done;
  7380:             }
  ```
  Consequences:
  - (`shown`) Bypasses `x86emul_get_fpu()` (`x86_emulate.c:345-426`), skipping `fail_if(!ops->get_fpu)`, guest `XCR0` checks (`SSE|YMM` / `ZMM|HI_ZMM|OPMASK`), `CR4.OSXSAVE`, `CR0.EM`, and `CR0.TS`.
  - (`shown`) In PV64 `ptwr_do_page_fault()`, `vcvtps2ph` bypasses `.get_fpu == NULL` and runs `stmxcsr`, the `vcvtps2ph` stub, and (on `ops->write` failure) `ldmxcsr` in Ring 0. In `private.h:633-642`, `_ASM_EXTABLE(.Lret%=, .Lfix%=)` only covers the stub call (`INDIRECT_CALL`), not the `pre` instruction `stmxcsr %[mxcsr]` (nor `ldmxcsr` at line 7378). If physical `CR0.TS == 1` when line 7367 executes (reachable via cross-vCPU instruction replacement after a benign `#PF` on a read-only L1 page table while `CR0.TS == 1`), `stmxcsr` raises `#NM` inside Xen Ring 0 without an extable entry -> `do_device_not_available()` (`xen/arch/x86/traps.c:2032-2044`) calls `fatal_trap(regs, false)` -> full host panic.
  - (`shown`) In HVM/PVH (where eager FPU keeps physical `CR0.TS == 0`, `i387.c:185`), an SMP guest racing a benign MMIO fault with `vcvtps2ph` while guest `XCR0` lacks `YMM` or `ZMM`/`OPMASK` causes hardware `#UD` inside the host emulation stub (`emulation_stub_failure`), or when `XCR0` has `YMM` set but guest `CR0.TS`/`CR0.EM`/`CR4.OSXSAVE` are set/cleared, silently executes `vcvtps2ph` in violation of guest FPU state isolation.
- Preconditions under Qubes defaults:
  Host CPU supports `F16C` (Ivy Bridge+ / Piledriver+, exposed by default via `/*A */` in `xen/include/public/arch-x86/cpufeatureset.h:141`) or `AVX512F` (`cpufeatureset.h:204`). For the PV64 Ring-0 `#NM` host panic: requires a PV64 domain with physical `CR0.TS == 1` (`HYPERVISOR_fpu_taskswitch(1)`) able to have its faulting code page concurrently updated by another vCPU (e.g., a compromised PV64 stubdom executing from a foreign-mapped page writable by its 2-vCPU HVM domain, or a multi-vCPU PV64 guest; Qubes stubdoms default to 1 vCPU at `tools/libs/light/libxl_dm.c:2085`, while HVM/PVH qubes default to 2 vCPUs at `qubes-core-admin/qubes/vm/qubesvm.py:903`). Could not establish whether Linux stubdom kernel mappings restrict executing from foreign-mapped HVM pages without inspecting stubdom kernel configuration (compromised stubdom kernel controls its own page tables). For HVM/PVH: any default 2-vCPU AppVM or HVM qube. XSM is off.
- Decisive observation for a lab test:
  On a PV64 guest with `CR0.TS=1` via `fpu_taskswitch(1)` triggering `ptwr_do_page_fault` with `vcvtps2ph` bytes observed at `insn_fetch`, Xen takes a fatal Ring-0 `#NM` trap (`fatal_trap`) at the `stmxcsr` instruction in `x86_emulate`. On an HVM/PVH guest with `CR0.TS=1` or `XCR0=0x3` racing MMIO emulation to `vcvtps2ph`, Xen either executes `vcvtps2ph` without raising `#NM` or logs `exception 6 (ec=0000) in emulation stub` from `emulation_stub_failure`.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`, `/srv/qubes-lab/repos/xen`): unfixed (`xen/arch/x86/x86_emulate/x86_emulate.c:7356-7440`). `git log -L` shows only `25cf3956b2` (drop `host_and_vcpu_must_have`), `66a9aa12e7` (prune excess `evex.z`), `d357f5f1e6` (`X86_EXC_*`).
  - `xsa-history.tsv`: no XSA covers missing `get_fpu()` in `vcvtps2ph`.
  - `/srv/qubes-lab/tracker`: grep for `vcvtps2ph` and `x86_emulate` returned no matches.
- r43 comparison:
  Present identically in `r43` (`xen/arch/x86/x86_emulate/x86_emulate.c:7397-7485`).
- Variants:
  Ran `xenidx.py similar r44:xen/arch/x86/x86_emulate/x86_emulate.c:x86_emulate` and `xenidx.py query --tree r44 "invoke_stub FPU or SIMD instruction without calling get_fpu or checking CR0.TS"`. Checked top hits `x86emul_0fae` (`0fae.c:70,86,96` — properly calls `get_fpu()` before `ldmxcsr`/`stmxcsr`/`fxsave`/`fxrstor`), `x86emul_fpu` (`fpu.c:100,106,132,233,254,312,338,403,425` — all call `get_fpu()`), `x86emul_0f01`, `x86emul_0fc7`, and every `invoke_stub`/`stmxcsr`/`ldmxcsr`/SIMD asm site in `x86_emulate.c`. Found one variant in `x86_emulate.c:3223` (`femms`, reported as `X44-0078-08`); all other FPU/SIMD paths call `get_fpu()`.
- Optional features/defaults:
  - `F16C` CPUID feature: enabled by default for all guests when present on host (`xen/include/public/arch-x86/cpufeatureset.h:141` `/*A */`; HVM/PVH uses `<cpu mode='host-passthrough'>` in `qubes-core-admin/templates/libvirt/xen.xml`). Guest cannot enable if host lacks `F16C`.
  - `AVX512F` CPUID feature: enabled by default when present on host (`cpufeatureset.h:204` `/*A */`).
  - `vcpus`: default `2` for AppVMs/HVM (`qubes-core-admin/qubes/vm/qubesvm.py:903`), `1` for PV64 stubdom (`tools/libs/light/libxl_dm.c:2085`). Guest cannot change vCPU count.
  - `CR0.TS` / `XCR0`: guest kernel controls both (`do_fpu_taskswitch` in PV64; `MOV CR0`/`XSETBV` in HVM/PVH).
- Ratings:
  - `defect: high` — Unambiguously missing `get_fpu()` before Ring-0 `stmxcsr`, `vcvtps2ph` stub, and `ldmxcsr`, bypassing `ops->get_fpu` NULL guard and hardware `CR0.TS`/`XCR0` preconditions.
  - `trigger under Qubes defaults: medium` — HVM/PVH reach is direct on default 2-vCPU qubes (`F16C` is ubiquitous on modern CPUs); the fatal PV64 Ring-0 `#NM` panic requires a PV64 domain with `CR0.TS=1` racing a shared writable code page (e.g., compromised PV64 stubdom + its HVM domain).

## LEAD X44-0078-02 | xen/arch/x86/x86_emulate/x86_emulate.c:8392 | emulation_stub_failure passes NULL stub.func to gprintk %15ph when reached from x86emul_fpu or x86_emul_rmw

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> either `x86emul_fpu()` (`x86_emulate.c:2074`, `fpu.c:487`) returning `X86EMUL_stub_failure` -> `dispatch_from_helper` (`x86_emulate.c:8114-8115`) -> `emulation_stub_failure:` (`x86_emulate.c:8378-8395`), OR `ops->rmw()` (`x86_emulate.c:8133`, `hvmemul_rmw` -> `x86_emul_rmw()` `rmw_cmpccxadd` at `x86_emulate.c:8488-8616`) returning `X86EMUL_stub_failure` -> `x86_emulate.c:8136-8137` -> `emulation_stub_failure:` (`x86_emulate.c:8378-8395`) -> `gprintk(XENLOG_INFO, ..., stub.func)` -> `guest_printk()` (`console.c:1068`) -> `vprintk_common()` (`console.c:1017`) -> `vsnprintf()` -> `pointer()` `case 'h':` (`xen/common/vsprintf.c:337-377`).
- What the attacker controls and what goes wrong:
  `x86_emulate()` initializes its local `struct x86_emulate_stub stub = {};` (`stub.func == NULL`, `x86_emulate.c:1275`). Both `x86emul_fpu()` (`fpu.c:92`) and `x86_emul_rmw()` (`x86_emulate.c:8490`) allocate their own local `stub` variable and return `X86EMUL_stub_failure` on a stub exception (note: both helpers also omit `put_stub(stub)` on their `emulation_stub_failure:` path, leaking a domain-page map). When `x86_emulate()` jumps to `emulation_stub_failure:`, its local `stub.func` is still `NULL`:
  ```c
  8387:     gprintk(XENLOG_WARNING,
  8388:             "exception %u (ec=%04x) in emulation stub (line %u)\n",
  8389:             stub_exn.info.fields.trapnr, stub_exn.info.fields.ec,
  8390:             stub_exn.line);
  8391:     gprintk(XENLOG_INFO, "  stub: %"__stringify(MAX_INST_LEN)"ph\n",
  8392:             stub.func);
  ```
  In `xen/drivers/char/console.c:1013-1017`, `vprintk_common()` disables IRQs, takes `console_lock`, and invokes `vsnprintf()` unconditionally before checking `guest_loglvl` (`printk_prefix_check` runs at line 1025). In `xen/common/vsprintf.c:337-377`, `%ph` dereferences `hex_buffer[i]` with no NULL check:
  ```c
   337:     case 'h': /* Raw buffer as hex string. */
   338:     {
   339:         const uint8_t *hex_buffer = arg;
   ...
   377:             str = number(str, end, hex_buffer[i], 16, 2, -1, ZEROPAD);
  ```
  Consequences:
  - (`shown`) Any stub exception other than `#MF` or `#XM` returned via `X86EMUL_stub_failure` from `x86emul_fpu()` or `x86_emul_rmw()` unconditionally dereferences `NULL` in Xen Ring 0 while holding `console_lock`, regardless of `guest_loglvl`, causing an immediate host `#PF` panic.
  - (`shown`) Outside this chunk, `fpu.c:486-487` and `x86_emulate.c:8615-8616` also return without calling `put_stub(stub)` on `emulation_stub_failure`, leaking the per-CPU stub domain-page mapping (including on guest-triggerable `#MF` in `fpu.c`!).
- Preconditions under Qubes defaults:
  Requires triggering a non-`#MF`/non-`#XM` hardware exception inside the stub of `x86emul_fpu()` or `x86_emul_rmw()` (`rmw_cmpccxadd`). Inspection of `fpu.c` and `rmw_cmpccxadd` (`8488-8515`) did not identify a direct encoding bug on standard x86_64 hosts that causes `#UD`/`#GP`/`#PF` inside those two stubs (all FPU opcodes in `fpu.c` are guarded by `fpu`/`cmov`/`sse3`, and `cmpccxadd` is guarded by `host_and_vcpu_must_have(cmpccxadd)`, `mode_64bit()`, `!vex.l` and is `/*a */` max-policy only in `cpufeatureset.h:308`). Could not establish whether any CPU erratum or unusual `hvmemul_rmw` mapping condition can fault inside those stubs. XSM is off.
- Decisive observation for a lab test:
  If `x86emul_fpu()` or `x86_emul_rmw()` returns `X86EMUL_stub_failure` with `stub_exn.info.fields.trapnr` other than `X86_EXC_MF`/`X86_EXC_XM`, Xen immediately crashes with a Ring-0 page fault at `CR2 = 0` inside `pointer()` (`vsprintf.c:377`) called from `x86_emulate` (`x86_emulate.c:8392`).
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:8455-8456`, `vsprintf.c:337-377`). `git log -L` shows `d357f5f1e6`, `cb3b3438c7`, `52ba201362`.
  - `xsa-history.tsv`: no XSA covers NULL `stub.func` in `emulation_stub_failure`.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:8476-8477`).
- Variants:
  Checked `xenidx.py similar` hits and all `X86EMUL_stub_failure` sites (`fpu.c:487`, `x86_emulate.c:8616`). No other helpers return `X86EMUL_stub_failure`.
- Optional features/defaults:
  - `guest_loglvl`: default `XENLOG_WARNING` (`console.c:167`), irrelevant because `vsnprintf()` runs before log-level filtering (`console.c:1017`).
  - `CMPCCXADD`: `/*a */` in `cpufeatureset.h:308` (max-policy only, not default-exposed to guests).
  - `FPU`: always enabled (`/*A */`).
- Ratings:
  - `defect: high` — Definite Ring-0 NULL pointer dereference in `x86_emulate.c:8392` -> `vsprintf.c:377` whenever `X86EMUL_stub_failure` carries a non-`#MF`/`#XM` exception.
  - `trigger under Qubes defaults: low` — No direct guest-controlled non-`#MF`/`#XM` fault trigger inside `x86emul_fpu()` or `x86_emul_rmw()` was established on standard x86_64 hosts (`CMPCCXADD` is also off by default).

## LEAD X44-0078-03 | xen/arch/x86/x86_emulate/x86_emulate.c:7208 | pextrb/pextrw/vpextrb/vpextrw write 1-2 bytes via =m (dst.val) without zeroing dst.val before 4-byte GPR writeback

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_66(0x0f3a, 0x14/0x15)` (`7179-7180`), `case X86EMUL_OPC_VEX_66(0x0f3a, 0x14/0x15)` (`7217-7218`), `case X86EMUL_OPC_EVEX_66(0x0f, 0xc5)` (`7232`), or `case X86EMUL_OPC_EVEX_66(0x0f3a, 0x14/0x15)` (`7241-7242`) -> `pextr:` (`x86_emulate.c:7188-7215`) -> register writeback (`x86_emulate.c:8306-8315`).
- What the attacker controls and what goes wrong:
  For register-destination forms (`dst.type == OP_REG`), `x86_emulate()` loads `dst.val` with the old 32-bit GPR value at lines `1452` (for EVEX `0x0f 0xc5`, `DstReg`) or `1506` (for `0x0f3a 0x14/0x15`, `DstMem`), then rewrites the stub destination to `(%rax)` (`&dst.val`) and runs `pextrb` (1-byte store) or `pextrw` (2-byte store) with a write-only output constraint `"=m" (dst.val)` without zeroing `dst.val`, and finally sets `dst.bytes = 4` so 4 bytes are written to `*dst.reg`:
  ```c
  7188:     pextr:
  7189:         opc[0] = b;
  7190:         /* Convert memory/GPR operand to (%rAX). */
  ...
  7195:         opc[1] = modrm & 0x38;
  7196:         opc[2] = imm1;
  7197:         place_ret(&opc[3]);
  ...
  7208:         invoke_stub("", "", "=m" (dst.val) : "a" (&dst.val));
  7209:         put_stub(stub);
  7210:
  7211:         ASSERT(!state->simd_size);
  7212:         dst.bytes = dst.type == OP_REG || b == 0x17 ? 4 : 1 << (b & 3);
  7213:         if ( b == 0x16 && (rex_prefix & REX_W) )
  7214:             dst.bytes = 8;
  7215:         break;
  ```
  Consequences:
  - (`shown`) Architecturally, `PEXTRB`/`PEXTRW`/`VPEXTRB`/`VPEXTRW` to a 32/64-bit GPR must zero-extend the extracted byte/word into the destination register. Here `dst.val` is never zeroed before line `7208`, so bytes `1..3` (for `pextrb`) or `2..3` (for `pextrw`) are not written by the stub and are copied into `*dst.reg` via `case 4: *dst.reg = (uint32_t)dst.val;` (`8312`).
  - (`shown`) If the compiler retains the prior assignment to `dst.val` (`1452`/`1506`), bytes `1..3` / `2..3` retain stale bits of the guest's old GPR value instead of zero.
  - (`inferred`) Because line `7208` declares `"=m" (dst.val)` (write-only, not `"+m"`), optimizing compilers (GCC 14 `-O2`) are permitted to dead-store-eliminate the earlier store to `dst.val` on the `pextr:` path, which would leave 2 to 3 bytes of uninitialized Xen hypervisor stack memory in bytes `1..3` (for `pextrb`) or `2..3` (for `pextrw`) and expose them to the guest in `*dst.reg`. (Could not verify exact GCC 14 codegen from source alone without disassembling the compiled object.)
- Preconditions under Qubes defaults:
  Any default 2-vCPU HVM or PVH qube on any host with `SSE4.1` (`cpufeatureset.h:131`, `/*A */`, universal on modern x86_64 CPUs) reaching `x86_emulate()` with a register-destination `pextrb`/`pextrw` (e.g., via cross-vCPU SMC race on an MMIO exit, since `hvmemul_validate` has no opcode filter on standard MMIO emulation). XSM is off.
- Decisive observation for a lab test:
  Inspect compiled `x86_emulate()` around `pextr:` (`7208`) to determine whether `dst.val` is dead-store-eliminated (leaking 2-3 stack bytes) or retains old GPR bytes; when emulating `pextrb $0, %xmm0, %eax` with non-zero `%eax` (e.g., `0xffffffff`), observe non-zero upper bytes `31:8` in `%eax` after emulation instead of `0x000000xx`.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:7252-7279`). `git log -L` shows `001bd91ad8`, `abf5fb62f7`, `9b7c3fabbc`.
  - `xsa-history.tsv`: no XSA covers `pextr:` unzeroed `dst.val`.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:7293-7320`).
- Variants:
  Checked `vmovw xmm, r/m16` (`4451-4484`): writes 2 bytes into `src.val` using `"+m" (src.val)` where `src.val` is zero-initialized at `1271`, avoiding both stale data and `"=m"` DSE. Checked `0fae.c:97` (`stmxcsr`): writes all 4 bytes. Checked `4076`, `5049` (`movmsk`/`kmov`): stub writes `%eax` directly with `"=a"`. No other partial-width `"=m" (dst.val)` site found.
- Optional features/defaults:
  - `SSE4_1` (and `AVX` / `AVX512BW`): default-exposed when present on host (`cpufeatureset.h:131`, `/*A */`; `xen.xml` `host-passthrough`).
  - `vcpus`: default `2` (`qubesvm.py:903`).
- Ratings:
  - `defect: high` — Definite architectural bug (`dst.val` not zeroed before 1/2-byte stub write) and potential 2-3 byte Xen stack disclosure if GCC DSE acts on `"=m" (dst.val)`.
  - `trigger under Qubes defaults: high` — `SSE4.1` and 2 vCPUs are default on every Qubes HVM/PVH qube (requires SMC race for `OP_REG` emulation when `CONFIG_HVM_FEP` is off).

## LEAD X44-0078-04 | xen/arch/x86/x86_emulate/x86_emulate.c:8213 | Masked EVEX memory broadcast overwrites op_bytes before op_mask masking, discarding mask bits above bit 0

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> any EVEX instruction supporting memory broadcast (`evex.brs == 1`) with non-zero opmask (`evex.opmsk != 0`), e.g. `vaddps`/`vmulps`/`vpaddd`/`vpxord`/`vfmadd*`/`vcmp*` (`3413-3441`, `3528-3549`, `4084-4093`, `4105-4141`, `5437-5442`, `6011-6034`, `7737-7823`) -> post-switch SIMD memory path (`x86_emulate.c:8209-8233`).
- What the attacker controls and what goes wrong:
  The guest supplies an EVEX instruction with `ea.type == OP_MEM`, `evex.brs == 1`, and `evex.opmsk != 0`, and controls the opmask register value (`op_mask`). At line `8210`, `op_bytes` is reduced from the vector size (`16 << evex.lr`) to `elem_bytes` before line `8215` computes the active element mask `full`:
  ```c
  8209:             EXPECT(elem_bytes > 0);
  8210:             if ( evex.brs )
  8211:             {
  8212:                 ASSERT((d & DstMask) != DstMem);
  8213:                 op_bytes = elem_bytes;
  8214:             }
  8215:             if ( evex.opmsk )
  8216:             {
  8217:                 ASSERT(!(op_bytes % elem_bytes));
  8218:                 full = ~0ULL >> (64 - op_bytes / elem_bytes);
  8219:                 op_mask &= full;
  8220:             }
  8221:             if ( fault_suppression )
  8222:             {
  8223:                 if ( !op_mask )
  8224:                     goto simd_no_mem;
  ```
  Consequences:
  - (`shown`) Because `op_bytes == elem_bytes` at line `8218`, `op_bytes / elem_bytes` is always `1`, `full` is always `1`, and `op_mask &= 1` discards all mask bits `1..31`.
  - (`shown`) Whenever bit 0 of `%k<n>` is `0` and any bit `>= 1` is `1`, `!op_mask` is true at line `8223`, jumping to `simd_no_mem:` (`8289`) and skipping `ops->read()`. The stub then executes on `mmvalp`, broadcasting the `0xaa` fill bytes from line `1320` into the active lanes of the guest vector register instead of the guest memory value, and failing to raise `#PF` on unmapped guest memory. (No Xen stack memory is leaked because `mmvalp` is filled with `0xaa` at line `1320`.)
- Preconditions under Qubes defaults:
  Any HVM or PVH qube running on an AVX-512 host (`AVX512F` is `/*A */` in `cpufeatureset.h:204`, exposed by default via `xen.xml` `host-passthrough`), executing a masked broadcast EVEX instruction on an emulated memory/MMIO operand (no SMC race needed). XSM is off.
- Decisive observation for a lab test:
  Emulate a masked EVEX broadcast load from MMIO (e.g., `vaddps (%rax){1to16}, %zmm1, %zmm0{%k1}` with `%k1 = 0x2`) and observe that no memory read occurs and lane 1 computes with `0xaaaaaaaa` instead of the memory operand.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:8273-8289`). `git log -L` shows `5c99a5ce74` and `ae9bfa9bc1`.
  - `xsa-history.tsv`: no XSA covers this defect.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:8295-8312`).
- Variants:
  Checked explicit broadcast opcodes at `avx512_broadcast:` (`5849-5856`, which fold `op_mask` before `avx512f_no_sae`) and `vpbroadcast{b,w}` (`6241`, which folds via `!op_mask` — minor over-broad check across all 64/32 bits for 128/256-bit forms). Ran `xenidx.py query --tree r44 "EVEX broadcast or opmask fault suppression checks in x86 emulator"`; no other file implements EVEX broadcast fault suppression.
- Optional features/defaults:
  - `AVX512F`: default-exposed when present on host (`cpufeatureset.h:204`, `/*A */`; `xen.xml` `host-passthrough`). Guest cannot enable if host lacks AVX-512F.
- Ratings:
  - `defect: high` — Clear logic ordering bug affecting every masked EVEX broadcast instruction (guest data corruption with `0xaa` and suppressed `#PF`, no hypervisor corruption or secret leak).
  - `trigger under Qubes defaults: high` — Directly reachable on any AVX-512 host via normal MMIO emulation without races.

## LEAD X44-0078-05 | xen/arch/x86/x86_emulate/x86_emulate.c:6203 | vpshldvw/vpshrdvw (0f38 0x70/72) and vpshldw/vpshrdw (0f3a 0x70/72) allow evex.brs on memory operands into host stub

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_EVEX_66(0x0f38, 0x70/0x72)` (`6201-6209`) -> `avx512f_no_sae:` (`3545-3549`) -> `simd_zmm:` (`3429-3441`), OR `case X86EMUL_OPC_EVEX_66(0x0f3a, 0x70/0x72)` (`7654-7662`) -> `avx512f_imm8_no_sae:` (`5438-5442`) -> `simd_imm8_zmm:` (`5359-5374`) -> `invoke_stub()` (`8297`) -> `emulation_stub_failure:` (`8378-8394`).
- What the attacker controls and what goes wrong:
  16-bit word AVX512-VBMI2 concatenate shifts (`VPSHLDVW`, `VPSHRDVW`, `VPSHLDW`, `VPSHRDW`) do not support memory broadcast (`EVEX.b=1` with `OP_MEM` is `#UD` on Intel and AMD CPUs). Neither case rejects `evex.brs`:
  ```c
  6201:     case X86EMUL_OPC_EVEX_66(0x0f38, 0x70): /* vpshldvw [xyz]mm/mem,[xyz]mm,[xyz]mm{k} */
  6202:     case X86EMUL_OPC_EVEX_66(0x0f38, 0x72): /* vpshrdvw [xyz]mm/mem,[xyz]mm,[xyz]mm{k} */
  6203:         generate_exception_if(!evex.w, X86_EXC_UD);
  6204:         elem_bytes = 2;
  6205:         /* fall through */
  6206:     case X86EMUL_OPC_EVEX_66(0x0f38, 0x71): /* vpshldv{d,q} [xyz]mm/mem,[xyz]mm,[xyz]mm{k} */
  6207:     case X86EMUL_OPC_EVEX_66(0x0f38, 0x73): /* vpshrdv{d,q} [xyz]mm/mem,[xyz]mm,[xyz]mm{k} */
  6208:         host_and_vcpu_must_have(avx512_vbmi2);
  6209:         goto avx512f_no_sae;
  ```
  (Identical pattern at `7654-7662` for `vpshldw`/`vpshrdw` -> `avx512f_imm8_no_sae`.) Both target labels (`3547` and `5440`) only check `generate_exception_if(ea.type != OP_MEM && evex.brs, X86_EXC_UD)`, and `decode.c` does not reject `evex.brs` for `0f38 0x70/72` or `0f3a 0x70/72`.
  Consequences:
  - (`shown`) For `ea.type == OP_MEM && evex.brs == 1`, `x86_emulate()` builds an invalid EVEX instruction with `EVEX.b=1` into the host stub and executes it via `invoke_stub()`.
  - (`shown`) The host CPU raises `#UD` inside the stub, hitting `emulation_stub_failure:` (`8387-8394`), logging `XENLOG_WARNING` + `XENLOG_INFO` to the hypervisor console (guest-triggerable hypervisor warning spam, rate-limited by guest loglvl) before injecting `#UD` to the guest. (Also line `8213` truncates `op_bytes` to `elem_bytes = 2` and reads 2 bytes before the stub `#UD`s.)
- Preconditions under Qubes defaults:
  Any HVM or PVH qube on a host with `AVX512_VBMI2` (e.g., Intel Ice Lake+/Tiger Lake+/Sapphire Rapids+, AMD Zen 4/Zen 5; `cpufeatureset.h:227` `/*A */`, default-exposed via `xen.xml` `host-passthrough`), via an SMP SMC race on an MMIO exit (direct execution without race faults `#UD` before EPT exit). XSM is off.
- Decisive observation for a lab test:
  Emulating `vpshldw $0, (%rax){1to32}, %zmm1, %zmm0` (or `vpshldvw`/`vpshrdw`/`vpshrdvw`) with `EVEX.b=1` and memory operand on an `AVX512_VBMI2` host logs `exception 6 (ec=0000) in emulation stub` from `emulation_stub_failure` instead of raising `#UD` cleanly in `x86_emulate()`.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:6255-6263`, `7718-7726`). `git log -L` shows `25cf3956b2`, `d357f5f1e6`, `b31b92314c`.
  - `xsa-history.tsv`: no XSA covers these 4 opcodes.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:6193-6201`, `7759-7767`).
- Variants:
  Audited every `goto avx512f_no_sae` and `goto avx512f_imm8_no_sae` in `x86_emulate.c`; every other byte/word AVX-512 integer instruction checks `generate_exception_if(evex.brs, X86_EXC_UD)`.
- Optional features/defaults:
  - `AVX512_VBMI2`: default-exposed when present on host (`cpufeatureset.h:227`, `/*A */`; `xen.xml` `host-passthrough`).
  - `vcpus`: default `2` (`qubesvm.py:903`).
- Ratings:
  - `defect: medium` — Missing `evex.brs` validation sends an invalid encoding into the host emulation stub (triggers `#UD` -> `emulation_stub_failure` warning rather than host crash).
  - `trigger under Qubes defaults: medium` — Requires an `AVX512_VBMI2` host and SMP SMC race.

## LEAD X44-0078-06 | xen/arch/x86/x86_emulate/x86_emulate.c:6797 | vsm3msg1/vsm3msg2 leave op_bytes=0 and unconditionally fail EXPECT(op_bytes)

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_VEX(0x0f38, 0xda)` / `case X86EMUL_OPC_VEX_66(0x0f38, 0xda)` (`6797-6801`) -> `simd_0f_ymm:` (`3379-3394`) -> `EXPECT(op_bytes);` (`8169`).
- What the attacker controls and what goes wrong:
  In `decode.c:441`, `ext0f38_table[0xda]` sets `.simd_size = simd_other`, so `x86emul_decode()` sets `s->op_bytes = 0` (`decode.c:953,1922`). Unlike `vsm4key4`/`vsm4rnds4` immediately below (`6807`: `op_bytes = 16 << vex.l;`) and `vsm3rnds2` (`7700`: `op_bytes = 16;`), `vsm3msg1` and `vsm3msg2` never assign `op_bytes = 16`:
  ```c
  6797:     case X86EMUL_OPC_VEX   (0x0f38, 0xda): /* vsm3msg1 xmm/mem,xmm,xmm */
  6798:     case X86EMUL_OPC_VEX_66(0x0f38, 0xda): /* vsm3msg2 xmm/mem,xmm,xmm */
  6799:         generate_exception_if(vex.w || vex.l, X86_EXC_UD);
  6800:         host_and_vcpu_must_have(sm3);
  6801:         goto simd_0f_ymm;
  ```
  Consequences:
  - (`shown`) Reaches `EXPECT(op_bytes)` at line `8169` with `op_bytes == 0` on every `vsm3msg1`/`vsm3msg2` emulation (both memory and register operands).
  - (`shown`) In debug builds (`CONFIG_DEBUG=y`), hits `ASSERT_UNREACHABLE()` (`private.h:485`), panicking the host.
  - (`shown`) In Qubes release builds (`CONFIG_DEBUG` unset), jumps to `unhandleable:` returning `X86EMUL_UNHANDLEABLE` (breaking emulation / causing guest failure).
- Preconditions under Qubes defaults:
  Any HVM or PVH qube on a host CPU with `SM3` (e.g., Intel Arrow Lake / Lunar Lake / Sierra Forest; `cpufeatureset.h:303` `/*A */`, default-exposed via `xen.xml` `host-passthrough`), executing `vsm3msg1` or `vsm3msg2` with an MMIO memory operand. Qubes ships non-debug Xen (`CONFIG_DEBUG` unset), so under Qubes defaults it returns `X86EMUL_UNHANDLEABLE` rather than panicking the host. XSM is off.
- Decisive observation for a lab test:
  Emulating `vsm3msg1 (%rax), %xmm1, %xmm0` on an `SM3`-capable host hits `ASSERT_UNREACHABLE()` in debug Xen or returns `X86EMUL_UNHANDLEABLE` in release Xen instead of completing.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:6861-6865`). `git log -L` shows `25cf3956b2` and `390777414a` ("x86emul: support SM3").
  - `xsa-history.tsv`: no XSA covers `vsm3msg1`/`vsm3msg2`.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:6912-6916`).
- Variants:
  Audited every `simd_other` entry in `decode.c` (all 58 table/code entries). Every other `simd_other` opcode either sets `op_bytes` or resets `state->simd_size = simd_none`, except `vpexpand*`/`vpcompress*` when `op_mask == 0` (`X44-0078-11`).
- Optional features/defaults:
  - `SM3`: default-exposed when present on host (`cpufeatureset.h:303`, `/*A */`; `xen.xml` `host-passthrough`).
  - `CONFIG_DEBUG`: unset in Qubes `xen/.config`.
- Ratings:
  - `defect: high` — Unconditional `ASSERT_UNREACHABLE()` (debug) / broken emulation (release) on every `vsm3msg1`/`vsm3msg2` execution.
  - `trigger under Qubes defaults: low` — Requires an `SM3`-capable CPU, and Qubes release builds do not panic on `EXPECT()` (only return `X86EMUL_UNHANDLEABLE`).

## LEAD X44-0078-07 | xen/arch/x86/x86_emulate/x86_emulate.c:7895 | vbitrev leaves elem_bytes=4 instead of 1 while permitting masked memory fault suppression

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_EVEX(6, 0x81)` (`7895-7900`) -> `simd_zmm:` (`3429-3441`) -> post-switch SIMD memory path (`8209-8255`).
- What the attacker controls and what goes wrong:
  `VBITREVB` (`EVEX.NP.MAP6.W0 81 /r`) reverses bits within each byte (`elem_bytes = 1`) and allows opmask `{k}{z}` (`evex.opmsk != 0` is permitted at line `7897`). `decode.c:1577` only sets `s->fp16 = true` when `s->evex.pfx == vex_66`, so for `EVEX.NP` (`vex_none`) with `evex.w == 0`, line `1313` sets `elem_bytes = 2 << (1 + 0) = 4`. Lines `7895-7900` never override `elem_bytes = 1`:
  ```c
  7895:     case X86EMUL_OPC_EVEX(6, 0x81): /* vbitrev [xyz]mm/mem,[xyz]mm */
  7896:         vcpu_must_have(avx512_bmm);
  7897:         generate_exception_if(evex.w || evex.brs || evex.reg != 0xf || !evex.RX,
  7898:                               X86_EXC_UD);
  7899:         avx512_vlen_check(false);
  7900:         goto simd_zmm;
  ```
  Consequences:
  - (`shown`) At lines `8218-8231`, `op_bytes / elem_bytes` evaluates to `4`/`8`/`16` instead of `16`/`32`/`64`, so `op_mask &= full` drops the upper 3/4 of mask bits (bits `16..63` on ZMM, `8..31` on YMM, `4..15` on XMM), and `first_byte *= 4` / `op_bytes = ... * 4` reads the wrong guest memory range (or jumps to `simd_no_mem:` when low mask bits are zero, feeding `0xaa` fill bytes from `mmvalp` into `vbitrevb` and suppressing `#PF`).
- Preconditions under Qubes defaults:
  Requires a host CPU with AMD `AVX512_BMM` and non-default CPUID configuration exposing `AVX512_BMM` (`cpufeatureset.h:336` marks `AVX512_BMM` as `/*a */`, max-policy only, not exposed by default). XSM is off.
- Decisive observation for a lab test:
  Emulating masked `vbitrevb (%rax), %zmm0{%k1}` with `%k1 = 0x10000` (only byte 16 active) skips `ops->read()` and reverses `0xaa` instead of guest memory byte 16.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:7959-7964`). `git log -L` shows `ea3d4312f7` ("x86emul: support AVX512-BMM").
  - `xsa-history.tsv`: no XSA covers `vbitrev`.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Not present in `r43` (`avx512_bmm` was introduced in Xen 4.22).
- Variants:
  Checked `case X86EMUL_OPC_EVEX(6, 0x80)` (`vbmac*`, `7889-7893`): rejects `evex.opmsk` at line `7891`, so `fault_suppression` is false and `elem_bytes` is unused. Checked all other byte/word EVEX cases (`4354`, `4386`, `4524`, `5540`, `5765`, `5810`, `6066`, `6154`, `6168`, `6204`, `6239`, `6783`, `7397`, `7657`), which all explicitly set `elem_bytes = 1` or `2`.
- Optional features/defaults:
  - `AVX512_BMM`: `/*a */` in `cpufeatureset.h:336` (max-policy only; not enabled by default under Qubes). Guest cannot enable it.
- Ratings:
  - `defect: medium` — Wrong `elem_bytes` causes wrong memory offsets/sizes and `0xaa` substitution on masked `vbitrevb` (guest data corruption only).
  - `trigger under Qubes defaults: low` — `AVX512_BMM` is not exposed by default (`/*a */`) and requires future AMD hardware supporting BMM.

## LEAD X44-0078-08 | xen/arch/x86/x86_emulate/x86_emulate.c:3223 | femms executes raw host asm without get_fpu(X86EMUL_FPU_mmx)

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC(0x0f, 0x0e)` (`x86_emulate.c:3221-3224`). (PV64 `ptwr_do_page_fault` rejects `0x0f 0x0e` in `pv_emul_is_mem_write()`, and `pv_emulate_privileged_op` rejects it in `validate()`.)
- What the attacker controls and what goes wrong:
  ```c
  3221:     case X86EMUL_OPC(0x0f, 0x0e): /* femms */
  3222:         host_and_vcpu_must_have(3dnow);
  3223:         asm volatile ( "femms" );
  3224:         break;
  ```
  `get_fpu(X86EMUL_FPU_mmx)` is never called before `asm volatile("femms")`.
  Consequences:
  - (`shown`) Skips `x86emul_get_fpu(X86EMUL_FPU_mmx)` (`x86_emulate.c:345-426`), failing to raise `#UD` when guest `CR0.EM == 1` and failing to raise `#NM` when guest `CR0.TS == 1`, while directly clearing x87/MMX tag state in hardware.
  - (`shown`) Does not panic an HVM/PVH host in Xen 4.22 because eager FPU switching keeps physical `CR0.TS == 0` for HVM/PVH (`i387.c:185`), and PV64 callers cannot reach `0x0f 0x0e`.
- Preconditions under Qubes defaults:
  Requires a legacy AMD CPU with 3DNow! (`cpufeatureset.h:154`, `/*A */`; removed by AMD after K10/Family 10h; absent on all Intel and AMD Zen CPUs) and an HVM/PVH SMP SMC race. XSM is off.
- Decisive observation for a lab test:
  On a 3DNow!-capable host, emulating `0x0f 0x0e` with guest `CR0.TS=1` or `CR0.EM=1` completes without raising `#NM` or `#UD`.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:3273-3276`). `git log -L` shows `25cf3956b2` and `0ebd84d588`.
  - `xsa-history.tsv`: no XSA covers `femms`.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:3186-3189`).
- Variants:
  `X44-0078-01` (`vcvtps2ph`) is the other missing `get_fpu()` case in `x86_emulate.c`. Compare with `emms` (`4809-4810`) and 3DNow! (`3234`), which properly call `get_fpu(X86EMUL_FPU_mmx)`.
- Optional features/defaults:
  - `3DNOW`: `/*A */` in `cpufeatureset.h:154`, but absent on modern x86_64 CPUs.
- Ratings:
  - `defect: medium` — Missing `get_fpu(X86EMUL_FPU_mmx)` skips architectural `CR0.EM`/`CR0.TS` checks; cannot reach Ring-0 `#NM` because PV64 callers filter it out and HVM/PVH uses eager FPU.
  - `trigger under Qubes defaults: low` — Requires obsolete pre-Bulldozer AMD 3DNow! hardware plus SMC race.

## LEAD X44-0078-09 | xen/arch/x86/x86_emulate/x86_emulate.c:3177 | 64-bit sysret copies r11 to eflags without clearing reserved MBZ bits or setting X86_EFLAGS_MBS

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC(0x0f, 0x07)` (`3117-3193`) -> `complete_insn:` (`8361-8369`) -> Intel VMX `vmx_vmexit_handler` -> `__vmwrite(GUEST_RFLAGS, regs->rflags | X86_EFLAGS_MBS)` (`xen/arch/x86/hvm/vmx/vmx.c:5030`).
- What the attacker controls and what goes wrong:
  In 64-bit mode, guest ring 0 controls `_regs.r11`. Line `3177` assigns `_regs.eflags` directly from `_regs.r11` clearing only `RF` and `VM`:
  ```c
  3177:             _regs.eflags = _regs.r11 & ~(X86_EFLAGS_RF | X86_EFLAGS_VM);
  ```
  Compare with `popf` (`2156-2158`) and `iret` (`2439-2441`), which mask with `EFLAGS_MODIFIABLE` and set `X86_EFLAGS_MBS`. `complete_insn:` (`8369`) only clears `X86_EFLAGS_RF`.
  Consequences:
  - (`shown`) Reserved MBZ bits (`3, 5, 15, 22..31`) in `_regs.r11` are copied into `ctxt->regs->eflags`, and `X86_EFLAGS_MBS` (bit 1) is not set by `x86_emulate()`.
  - (`shown`) On Intel VMX, `vmx.c:5030` ORs `X86_EFLAGS_MBS` before `__vmwrite(GUEST_RFLAGS, ...)`, but does not mask reserved MBZ bits (`3, 5, 15, 22..31`). Under Intel VMX guest-state checks, a reserved MBZ bit set in `GUEST_RFLAGS` causes VM-entry failure (`EXIT_REASON_INVALID_GUEST_STATE`), crashing only the offending guest domain (no host impact).
- Preconditions under Qubes defaults:
  Any 2-vCPU HVM or PVH qube on Intel VMX (`SYSCALL` is `/*A */` in `cpufeatureset.h:146`, `EFER.SCE=1` set by Linux guest kernel) racing an MMIO exit at CPL 0 with `sysret` (`0x48 0x0f 0x07`) while `r11` has reserved bits set. XSM is off.
- Decisive observation for a lab test:
  Emulating 64-bit `sysret` with `r11 = 0xfff00000` leaves reserved MBZ bits set in `ctxt->regs->eflags` (causing VMX VM-entry failure on Intel rather than masking them per SDM `RFLAGS <- (R11 & 0x3c7fd7) | 2`).
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:3229`). `git log -L` shows `753ab41b8b` ("x86emul: support SYSRET").
  - `xsa-history.tsv`: no XSA covers reserved EFLAGS bits in `sysret`.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:3142`).
- Variants:
  Checked `popf` (`2156-2158`), `iret` (`2439-2441`), `sahf` (`2165`), `syscall` (`3070,3079`), `sysenter` (`3887`), `sysexit` (`3924-3962`). All other EFLAGS loaders mask reserved bits properly.
- Optional features/defaults:
  - `SYSCALL`: `/*A */` (`cpufeatureset.h:146`), enabled by default.
  - `vcpus`: default `2` (`qubesvm.py:903`).
- Ratings:
  - `defect: medium` — Architectural bug that produces invalid guest `GUEST_RFLAGS` on Intel VMX (self-DoS of the guest only, no host corruption or privilege escalation).
  - `trigger under Qubes defaults: medium` — Reachable from guest CPL 0 on default 2-vCPU Intel HVM/PVH qubes via SMC race.

## LEAD X44-0078-10 | xen/arch/x86/x86_emulate/x86_emulate.c:5923 | VEX/EVEX vmovntdqa rewrites b=0x6f while keeping ext=ext_0f38, bypassing the alignment #GP(0) check

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_VEX_66(0x0f38, 0x2a)` (`5919-5932`) or `case X86EMUL_OPC_EVEX_66(0x0f38, 0x2a)` (`5934-5941`) -> post-switch alignment check (`8188-8207`).
- What the attacker controls and what goes wrong:
  Both VEX and EVEX `vmovntdqa` rewrite `b = 0x6f` and `vex.opcx/evex.opcx = vex_0f` (to emulate via `vmovdqa`), but leave `ext` (`state->ext`) as `ext_0f38`:
  ```c
  5923:         b = 0x6f;
  ...
  5928:             vex.opcx = vex_0f;
  ...
  5939:         b = 0x6f;
  5940:         evex.opcx = vex_0f;
  ```
  Then at lines `8188-8207`:
  ```c
  8189:                  (vex.opcx
  8190:                   ? /* vmov{{a,nt}p{s,d},{,nt}dqa,ntdq} are exceptions. */
  8191:                     ext == ext_0f
  8192:                     ? ((b | 1) != 0x29 && b != 0x2b &&
  8193:                        ((b | 0x10) != 0x7f || vex.pfx != vex_66) &&
  8194:                        b != 0xe7)
  8195:                     : (ext != ext_0f38 || b != 0x2a)
  ```
  Consequences:
  - (`shown`) Because `ext == ext_0f38` and `b == 0x6f != 0x2a`, line `8195` evaluates to `true`, setting `mxcsr = MXCSR_MM` and skipping the `is_aligned()` `#GP(0)` check at line `8204`. Unaligned VEX/EVEX `vmovntdqa` succeeds instead of raising `#GP(0)` (functional emulation inaccuracy only; `mmvalp` is 64-byte aligned so the host stub does not fault).
- Preconditions under Qubes defaults:
  Any HVM/PVH qube on an AVX/AVX2/AVX-512 host emulating unaligned `vmovntdqa` (via MMIO exit or SMC race). XSM is off.
- Decisive observation for a lab test:
  Emulating `vmovntdqa 1(%rax), %xmm0` (unaligned) completes without `#GP(0)`, whereas legacy `movntdqa 1(%rax), %xmm0` raises `#GP(0)`.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): unfixed (`x86_emulate.c:5971-5993`, `8253-8267`). `git log -L` shows `d357f5f1e6` and `ae9bfa9bc1`.
  - `xsa-history.tsv`: no XSA covers this defect.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:5901-5923`, `8274-8293`).
- Variants:
  Checked all other `b = ...` rewrites in `x86_emulate.c` (only `vmovntdqa` at `5923,5939` and EVEX `vpextrw` at `7236`, which handles its own stub directly).
- Optional features/defaults:
  - `AVX` / `AVX2` / `AVX512F`: default-exposed when present on host (`cpufeatureset.h` `/*A */`).
- Ratings:
  - `defect: low` — Functional emulation inaccuracy (missing `#GP(0)` on unaligned VEX/EVEX `vmovntdqa`); zero host impact.
  - `trigger under Qubes defaults: high` — Reachable on any AVX host via normal MMIO emulation.

## LEAD X44-0078-11 | xen/arch/x86/x86_emulate/x86_emulate.c:6189 | vpexpand/vpcompress with zero op_mask set op_bytes=0 and fail EXPECT(op_bytes) (fixed in upstream 4.23 cf90c8a48a)

- Entry point and call chain:
  HVM/PVH guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case X86EMUL_OPC_EVEX_66(0x0f38, 0x62/0x63/0x88..0x8b)` (`6165-6193`) -> `simd_zmm:` (`3429-3441`) -> `EXPECT(op_bytes);` (`8169`).
- What the attacker controls and what goes wrong:
  Guest sets `%k<n> = 0` (`op_mask == 0`) with `evex.opmsk != 0` and executes any of `vpexpand{b,w,d,q}`, `vpcompress{b,w,d,q}`, `vexpandp{s,d}`, `vcompressp{s,d}` on an emulated memory operand:
  ```c
  6187:             op_mask &= ~0ULL >> (64 - n);
  6188:             n = hweight64(op_mask);
  6189:             op_bytes = n * elem_bytes;
  6190:             if ( n )
  6191:                 op_mask = ~0ULL >> (64 - n);
  ```
  Consequences:
  - (`shown`) When `n == 0`, line `6189` sets `op_bytes = 0`, which fails `EXPECT(op_bytes)` at line `8169`.
  - (`shown`) In debug builds (`CONFIG_DEBUG=y`), hits `ASSERT_UNREACHABLE()` (host panic).
  - (`shown`) In Qubes release builds (`CONFIG_DEBUG` unset), returns `X86EMUL_UNHANDLEABLE` instead of completing with zero memory accesses (and zeroing destination under `{z}` for expand).
- Preconditions under Qubes defaults:
  Any HVM or PVH qube on an AVX-512 host (`AVX512F` / `AVX512_VBMI2`, `/*A */` in `cpufeatureset.h`) emulating expand/compress with a zero opmask on MMIO (or via SMC race). Qubes ships `CONFIG_DEBUG` unset, so release Xen does not panic. XSM is off.
- Decisive observation for a lab test:
  Emulating `vcompressps %zmm0, (%rax){%k1}` or `vpexpandd (%rax), %zmm0{%k1}{z}` with `%k1 = 0` hits `ASSERT_UNREACHABLE()` in debug Xen or returns `X86EMUL_UNHANDLEABLE` in release Xen.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): **already fixed** by commit `cf90c8a48a` ("x86emul: V{,P}{COMPRESS,EXPAND}* can (wrongly) trigger assertion"), which moved `op_bytes = n * elem_bytes;` inside `if ( n )`. Not backported to `r44` (4.22.0) or `r43` (4.19.6).
  - `xsa-history.tsv`: no XSA.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:6180-6185`).
- Variants:
  `X44-0078-06` (`vsm3msg1`/`vsm3msg2`) hits the same `EXPECT(op_bytes)` check at line `8169`.
- Optional features/defaults:
  - `AVX512F` / `AVX512_VBMI2`: default-exposed when present on host (`cpufeatureset.h:204,227`, `/*A */`).
  - `CONFIG_DEBUG`: unset in Qubes `xen/.config`.
- Ratings:
  - `defect: high` — Unconditional `ASSERT_UNREACHABLE()` (debug) / broken emulation (release); already confirmed and fixed in upstream 4.23 (`cf90c8a48a`).
  - `trigger under Qubes defaults: medium` — Reachable on AVX-512 hosts, but Qubes release builds do not panic on `EXPECT()`.

## LEAD X44-0078-12 | xen/arch/x86/x86_emulate/x86_emulate.c:2464 | aam overwrites _regs.al before dividing to compute _regs.ah, always yielding AH=0 (fixed in upstream 4.23 4c1aba82cf)

- Entry point and call chain:
  16/32-bit HVM guest -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1256`) -> `case 0xd4:` (`x86_emulate.c:2456-2471`).
- What the attacker controls and what goes wrong:
  ```c
  2463:             generate_exception_if(!n, X86_EXC_DE);
  2464:             _regs.al = _regs.al % n;
  2465:             _regs.ah = _regs.al / n;
  ```
  Consequences:
  - (`shown`) `_regs.al` is overwritten with `_regs.al % n` (strictly `< n`) before computing `_regs.ah = _regs.al / n`, so `_regs.ah` is always `0` instead of `orig_al / n` (functional guest emulation bug only; zero host impact).
- Preconditions under Qubes defaults:
  16-bit or 32-bit HVM guest (e.g., real-mode BIOS/boot or 32-bit HVM qube; `0xd4` is `not_64bit`, `#UD` in 64-bit mode) emulating `AAM`. XSM is off.
- Decisive observation for a lab test:
  Emulating `aam $10` (`0xd4 0x0a`) with `AL = 25` produces `AH = 0, AL = 5` instead of `AH = 2, AL = 5`.
- Duplicate search:
  - Newest upstream Xen 4.23 (`119f9b8f47`): **already fixed** by commit `4c1aba82cf` ("x86emul: Fix AAM emulation AH output"). Not backported to `r44` (4.22.0) or `r43` (4.19.6).
  - `xsa-history.tsv`: no XSA.
  - `/srv/qubes-lab/tracker`: no matches.
- r43 comparison:
  Present identically in `r43` (`x86_emulate.c:2458-2459`).
- Variants:
  Checked `aad` (`2460`), `daa`/`das` (`1647-1670`), `aaa`/`aas` (`1672-1682`). None share this ordering bug.
- Optional features/defaults:
  - 16/32-bit guest mode: always available inside HVM qubes (e.g., real-mode boot).
- Ratings:
  - `defect: low` — Functional emulation bug only (wrong `AH` output); zero security impact.
  - `trigger under Qubes defaults: medium` — Reachable in 16/32-bit HVM emulation (e.g. real mode or 32-bit HVM guest).
