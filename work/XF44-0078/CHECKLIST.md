# Bug-Class Checklist: X44-0078 (`xen/arch/x86/x86_emulate/x86_emulate.c:1236-8401`)

Scope note cross-check: `scope.tsv` describes `xen/arch/x86/x86_emulate/x86_emulate.c` as reached by HVM and PVH qubes. Code review of callers shows `x86_emulate()` is also reached by PV64 stub domains (and PV64 dom0) through `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1393`), `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287`), and `mmio_ro_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:408,412`), in addition to `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`). `xen/arch/x86/mm/shadow/multi.c` is not built (`CONFIG_SHADOW_PAGING` is unset in `xen/.config`).

## a. Sizes, counts, and indices from a guest
- Checked `DstBitBase` signed/unsigned bit-offset math and `truncate_ea()` (`1457-1486`).
- Checked string `rep_*` repetition clamping (`get_rep_prefix`, `truncate_ea_and_reps`, `register_address_adjust` with `int _inc` at `287`, `1823-1896`, `2175-2261`) against caller bounds (`hvmemul_virtual_to_linear` caps `*reps` at `4096` in `hvm/emulate.c:962,980`; `pv/emul-priv-op.c:671,740` breaks on `hypercall_preempt_check()`; `hvmemul_rep_*_discard` is only reachable under `vm_event` introspection).
- Checked `enter` nesting count `n = imm2 & 31` (`2343-2359`) and `bound` signed comparisons (`1748-1751`).
- Checked shift widths and `op_bytes` / `elem_bytes` computations across all legacy/VEX/EVEX/XOP SIMD paths (`1313`, `3495`, `3512`, `3836`, `4098`, `4107`, `4118`, `4140`, `4157`, `4321`, `4354`, `4361`, `4366`, `4386`, `4501`, `4518`, `4524`, `4548`, `4620`, `4690`, `4707`, `4892`, `4911`, `5540`, `5550`, `5739`, `5809-5810`, `5816`, `5824`, `5841-5856`, `5900`, `6132`, `6154`, `6184-6192`, `6239`, `6383-6386`, `6505-6508`, `6660-6662`, `6794`, `6807`, `7314`, `7335-7344`, `7753`, `7764`, `7775`, `7786`, `7796`, `7865`, `8209-8233`), including `evex.lr == 3` before `avx512_vlen_check()`.
- Checked `op_mask` width with `KMOVW` vs `KMOVQ` (`1399`) against every consumer (`5854`, `6187`, `6241`, `6508`, `6662`, `7336`, `8218`).
- Leads: `X44-0078-04`, `X44-0078-06`, `X44-0078-07`, `X44-0078-11`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked GPR decoding via `decode_gpr()` (`x86_emulate.h:708`) and `_decode_gpr()` (`x86_emulate.c:1135`): both mask the index with a power-of-two `ARRAY_SIZE - 1` mask documented as an `array_access_nospec()` stand-in.
- Checked 3DNow! table indexing `_3dnow_table[(imm1 >> 4) & 0xf]` and `_3dnow_ext_table[(imm1 >> 4) & 0xf]` (`3227, 3229`): 16-entry tables masked with `& 0xf`.
- Checked `pmov_convert_delta[b & 7]` (`5739, 5809, 5900`): reached only from switch cases restricting `b & 7` to `0..5` within a 6-element table.
- Checked `sse_prefix[(vex).pfx - 1]` inside `copy_REX_VEX` (`83`): `vex.pfx` is a 2-bit bitfield guarded by `if ( (vex).pfx )` (`1..3`).
- Checked stack array indexing in `vgather`/`vscatter` (`index.dw[i]`/`qw[i]`, `mask.dw[i]`/`qw[i]` at `6388-6422`, `6510-6543`, `6664-6713`): `i` and `j` are bounded by `n <= 16` (32-bit) or `<= 8` (64-bit) matching the union sizes.
- Leads: none.

## c. Double fetch, guest memory used after check, unchecked guest handles
- Checked all guest memory accesses: `x86_emulate()` performs no direct `copy_from_guest` / `copy_to_guest` calls and accesses guest memory exclusively through `ops->insn_fetch`, `ops->read`, `ops->write`, `ops->cmpxchg`, `ops->rmw`, `ops->blk`, and `ops->rep_*`.
- Checked private-copy discipline before validation: `invpcid` (`6281-6311`) copies the 16-byte descriptor into `mmvalp` before validating PCID/address; `enqcmd`/`enqcmds` (`7037-7054`) copy 64 bytes into `mmvalp` before validating/rewriting `data32[0]`; `vgather`/`vscatter` copy index/mask/vector state into local buffers before element loops; `cmpxchg` (`5185-5232`) re-validates via atomic `ops->cmpxchg`.
- Checked cross-vCPU self-modifying-code (SMC) double-fetch between the guest instruction execution that traps into Xen and `ops->insn_fetch` inside `x86emul_decode()`: this allows an SMP HVM/PVH guest (or PV64 domain with a shared writable code page) to present arbitrary opcodes to `x86_emulate()` after trapping on a benign instruction.
- Leads: `X44-0078-01`, `X44-0078-03`.

## d. Locking, RCU, teardown races, use after free
- Checked lock usage: `x86_emulate()` acquires no spinlocks or RCU locks directly and operates on per-vCPU shadow `_regs`, stack locals (`state`, `mmvalp`), and the per-CPU emulation stub mapped via `get_stub()`/`put_stub()`.
- Checked error-path cleanup of `console_lock` interaction when `emulation_stub_failure` (`8391-8392`) calls `gprintk()` -> `vprintk_common()` (`console.c:1014,1017`), which takes `console_lock` with local IRQs disabled before calling `vsnprintf()` on `stub.func`.
- Checked `get_stub()`/`put_stub()` lifecycle across `x86_emulate()` and helper transitions (`x86emul_fpu`, `x86_emul_rmw`).
- Leads: `X44-0078-02`.

## e. Reference counts and resource leaks on error paths
- Checked page/domain/grant refcounts: none are acquired directly inside `x86_emulate()`.
- Checked per-call resource pairing for `get_stub()`/`put_stub()` (which maps/unmaps the per-CPU stub page via `map_domain_page`/`unmap_domain_page`) and `get_fpu()`/`put_fpu()`: every path inside `x86_emulate()` reaches `put_stub(stub)` at `done:` (`8373`), and multi-stub instructions (`1408`, `5598`, `5994`, `6380`, `6444`, `6502`, `6572`, `6657`, `6725`) release the first stub before acquiring the next.
- Checked `get_fpu()`/`put_fpu()` calls before every `invoke_stub` and raw FPU/SIMD inline assembly (`1391`, `3223`, `3370`, `3380`, `3430`, `3601`, `3606`, `3635`, `3682`, `3688`, `3758`, `3770`, `3776`, `3833`, `4001`, `4061`, `4063`, `4072`, `4309`, `4416`, `4421`, `4426`, `4466`, `4578`, `4584`, `4590`, `4649`, `4654`, `4659`, `4769`, `4810`, `4836`, `4964`, `4994`, `5037`, `5071`, `5343`, `5362`, `5562`, `5567`, `5573`, `5637`, `5642`, `5685`, `5691`, `5969`, `6255`, `6352`, `6472`, `6634`, `7148`, `7153`, `7184`, `7223`, `7254`, `7367`, `7378`, `7489`, `7582`, `7588`, `8203`). Found `get_fpu()` omitted in `vcvtps2ph` (`7292-7385`) and `femms` (`3221-3224`).
- Leads: `X44-0078-01`, `X44-0078-08`.

## f. Error paths leaving state half-updated
- Checked shadow register commit: `_regs` is written back to `*ctxt->regs` only at `complete_insn:` (`8362`); failure paths jump to `done:` (`8371`) without committing `_regs`.
- Checked `far_call` (`2055-2064`), `far_jmp` (`2560-2564`), `ret` (`2307-2317`, `2380-2389`), `iret` (`2424-2446`), `syscall`/`sysret`/`sysenter`/`sysexit` (`3032-3193`, `3875-3962`), `lkgs` (`2903-2933`), `vgather`/`vscatter` partial progress (`6446`, `6574`, `6727`), and `vcvtps2ph` MXCSR rollback (`7367-7380`).
- Checked register/state corruption paths: `aam` overwrites `_regs.al` before computing `_regs.ah` (`2464-2465`), 64-bit `sysret` leaves reserved MBZ bits in `_regs.eflags` (`3177`, `8369`), and VEX/EVEX `vmovntdqa` overwrites `b = 0x6f` while keeping `ext = ext_0f38` so the alignment check at `8195` is bypassed.
- Leads: `X44-0078-01`, `X44-0078-09`, `X44-0078-10`, `X44-0078-12`.

## g. Hypercall continuations and preemption
- Checked all loops inside `x86_emulate()`: `pusha`/`popa` (8 iterations, `1713, 1725`), `enter` (`<= 31` iterations, `2343-2355`), `avx512_broadcast` (`<= 16` iterations, `5854`), AVX2 `vgather` (`<= 8` iterations with `local_events_need_delivery()` at `6411`), AVX-512 `vgather` (`<= 16` iterations with `local_events_need_delivery()` at `6537`), AVX-512 `vscatter` (`<= 16` iterations with `local_events_need_delivery()` at `6707` and bounded overlap scan `<= 16` at `6684`).
- Checked string instructions: `cmps`/`lods`/`scas` execute one element per call (`2200-2269`); `ins`/`outs`/`movs`/`stos` rely on `ops->rep_*` preemption/clamping (`hvm/emulate.c:962`, `pv/emul-priv-op.c:671,740`).
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked `CONFIG_DEBUG` in `xen/.config` (unset in Qubes release builds, compiling out `ASSERT()` and `ASSERT_UNREACHABLE()` while keeping `EXPECT()` fallback to `goto unhandleable;` and keeping `fatal_trap()`/`domain_crash()` active).
- Audited every `ASSERT()`, `ASSERT_UNREACHABLE()`, `EXPECT()`, `invoke_stub()`, and `emulation_stub_failure` (`8378-8396`) path:
  - `vcvtps2ph` executes `stmxcsr` (in `invoke_stub` `pre`, outside `_ASM_EXTABLE`) and `ldmxcsr` (`7367, 7378`) without `get_fpu()`, triggering unhandled Ring-0 `#NM` -> `fatal_trap()` host panic when physical `CR0.TS == 1`.
  - `emulation_stub_failure` (`8391-8392`) passes `stub.func` (`NULL` when dispatched from `x86emul_fpu` at `8115` or `ops->rmw` at `8137`) to `gprintk("%15ph")` -> unconditional `vsnprintf` NULL dereference in `vsprintf.c:377`.
  - `vpshldvw`/`vpshrdvw` (`6201-6209`) and `vpshldw`/`vpshrdw` (`7654-7662`) omit `evex.brs` checks on memory operands, triggering `#UD` inside the host stub -> `emulation_stub_failure`.
  - `vsm3msg1`/`vsm3msg2` (`6797-6801`) and `vpexpand*`/`vpcompress*` with `op_mask == 0` (`6182-6193`) reach `EXPECT(op_bytes)` at `8169` with `op_bytes == 0`.
- Leads: `X44-0078-01`, `X44-0078-02`, `X44-0078-05`, `X44-0078-06`, `X44-0078-11`.

## i. Data copied to a guest that wasn't fully initialised
- Checked `mmvalp`: initialized with `memset(mmvalp, 0xaa, sizeof(*mmvalp))` (`1320`) prior to instruction execution; however `0xaa` sentinel bytes are substituted for guest memory on masked EVEX broadcasts (`8210-8225`) and masked `vbitrev` (`7895-7900`).
- Checked `dst.val` / `src.val` / `sreg` / `leaf` / `index` / `mask` writeback paths:
  - `pextr:` (`7208-7214`) executes `pextrb`/`pextrw`/`vpextrb`/`vpextrw` into `&dst.val` (1 or 2 bytes written) with write-only `"=m" (dst.val)` without zeroing `dst.val`, then copies 4 bytes (`dst.bytes = 4`) into `*dst.reg` for `dst.type == OP_REG`.
  - Checked `vmovw` (`4451-4484`): uses `"+m" (src.val)` where `src.val` is zero-initialized at `1271`.
  - Checked `vscatter` (`6620-6691`): masked-off slots of stack `index` are never written to guest memory.
- Leads: `X44-0078-03`, `X44-0078-04`, `X44-0078-07`.

## j. 32-bit compat translation, PV/HVM/PVH differences, state of other vCPUs
- Checked `CONFIG_PV32` (unset in Qubes `xen/.config`). Checked 16/32/compat/64-bit guest execution paths inside `x86_emulate()` (`mode_64bit()`, `ctxt->lma`, `op_bytes`, `ad_bytes`, `sp_size`, `vzeroall`/`vzeroupper` 32-bit manual zeroing at `4772-4803`, `vex.w`/`evex.w` 32-bit clearing).
- Checked PV64 vs HVM/PVH differences: PV64 stub domains reach `x86_emulate()` via `ptwr_do_page_fault()` (`ptwr_emulate_ops`, `.get_fpu = NULL`, `.validate = pv_emul_is_mem_write`) and `pv_emulate_privileged_op()`, and PV64 allows setting physical `CR0.TS = 1` via `do_fpu_taskswitch(1)` (`i387.c:185`, `pv/misc-hypercalls.c:40`), whereas HVM/PVH keeps physical `CR0.TS = 0` via eager FPU while loading guest `XCR0` into hardware (`domain.c:2130`).
- Checked other vCPUs' state: concurrent instruction modification by another vCPU (HVM/PVH default 2 vCPUs; or HVM guest writing a foreign-mapped page executed by its PV64 stubdom) interacts with `ops->insn_fetch` double-fetch.
- Leads: `X44-0078-01`, `X44-0078-03`, `X44-0078-09`, `X44-0078-12`.

## k. XSM checks
- Checked `CONFIG_XSM` in `xen/.config` (unset in Qubes; dummy policy applies).
- Checked privilege enforcement inside `x86_emulate()` before delegating to caller ops: `hlt` (`2567`), `cli`/`sti` (`2779, 2789`), `lldt`/`ltr` (`2875`), `sldt`/`str` (`2872`), `lkgs` (`2906`), `clts` (`3110`), `sysret` (`3128`), `invd`/`wbinvd`/`wbnoinvd` (`3197`), `mov cr/dr` (`3557`), `wrmsr`/`rdtsc`/`rdmsr` (`3842, 3851, 3867`), `sysexit` (`3927`), `cpuid` (`5099`), `invpcid` (`6279`), `enqcmds` (`7031`), and `in`/`out`/`ins`/`outs` (`ioport_access_check` at `1821, 1863, 2517`). All enforce ring 0 / IOPL / TSD / UMIP / I/O bitmap checks before calling `ops->*`.
- Leads: none.

## l. Chunk's own XSA history
- Reviewed all 18 historical XSAs touching `x86_emulate.c` (`XSA-66, 105, 106, 110, 123, 186, 190, 191, 195, 196, 200, 204, 254, 375, 469, 470, 542, 551`).
- Speculative/stub hardening (`XSA-375`, `XSA-469`, `XSA-470`): verified `invoke_stub` includes `block_speculation()` (`private.h:633`) and all stub builders use `place_ret()` rather than raw `0xc3`.
- Missing encoding/FPU/precondition validation before stub execution (`XSA-190/191/195/196/200/204/254/542/551` class): found remaining gaps in `vcvtps2ph` (`X44-0078-01`), `emulation_stub_failure` NULL `stub.func` (`X44-0078-02`), `vpshldvw`/`vpshrdvw`/`vpshldw`/`vpshrdw` (`X44-0078-05`), `vsm3msg1`/`vsm3msg2` (`X44-0078-06`), `femms` (`X44-0078-08`), and `vpexpand*`/`vpcompress*` (`X44-0078-11`).
- Uninitialized data / architectural state checks (`XSA-66/105/106/110/123/186` class): found unzeroed `=m` `dst.val` in `pextr:` (`X44-0078-03`) and unmasked reserved EFLAGS bits in 64-bit `sysret` (`X44-0078-09`).
- Leads: `X44-0078-01`, `X44-0078-02`, `X44-0078-03`, `X44-0078-05`, `X44-0078-06`, `X44-0078-08`, `X44-0078-09`, `X44-0078-11`.
