# Bug-Class Pass: X44-0077 (`xen/arch/x86/x86_emulate/x86_emulate.c:1-1235`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_XEN_SHSTK=y`, `CONFIG_XEN_IBT=y`, `CONFIG_PV32=n`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`, `CONFIG_DEBUG=n`).

## Reachability Note Check (`scope.tsv`)

`scope.tsv` describes `xen/arch/x86/x86_emulate/x86_emulate.c` as:
"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default".

Cross-checking callers of `x86_emulate()` in `r44` shows that **PV64 guests (specifically Qubes OS PV64 Linux stub domains `*-dm` and PV64 dom0)** also reach `x86_emulate.c`:
- `xen/arch/x86/pv/emul-priv-op.c:1393` (`pv_emulate_privileged_op` -> `x86_emulate(&ctxt.ctxt, &priv_op_ops)`)
- `xen/arch/x86/pv/ro-page-fault.c:287` (`ptwr_do_page_fault` -> `x86_emulate(ctxt, &ptwr_emulate_ops)`)
- `xen/arch/x86/pv/ro-page-fault.c:408,412` (`mmio_ro_do_page_fault` -> `x86_emulate(ctxt, &mmcfg_intercept_ops)` / `&mmio_ro_emulate_ops`, hardware domain only)

The PV64 writable-pagetable path (`ptwr_do_page_fault`) directly reaches `LEAD X44-0077-01`.

## Bug Classes

### (a) Sizes, counts, and indices from a guest
- Checked static tables (`_3dnow_table[16]` lines 17-37, `_3dnow_ext_table[16]` lines 39-45, `pmov_convert_delta[6]` line 48, `sse_prefix[3]` line 51, `cpu_user_regs_gpr_offsets[16]` lines 1098-1117, `byte_reg_offsets[8]` lines 1122-1131) and their indexers: `copy_REX_VEX` (82, 2-bit `vex.pfx` checked non-zero before `vex.pfx - 1`), `_decode_gpr` (1137-1145, power-of-two `BUILD_BUG_ON` and `&= 7`), `decode_vex_gpr` (1152, `~vex_reg & (mode_64bit() ? 0xf : 7)` -> `decode_gpr` `&= 15`).
- Checked stack alignment arithmetic in `DECLARE_ALIGNED` (116-120) for 16-byte and 64-byte aligned types on 8-byte `long` stack slots.
- Checked address and counter width calculations in `_register_address_increment` (285-296, `_width == sizeof(unsigned long)` guard prevents shift by 64), `get_loop_count` (499-505), `put_loop_count` (507-516), `__put_rep_prefix` (543-557), and `truncate_ea_and_reps` (569-582, zero/wrap clipping for `DF=0` and `DF=1`).
- Checked 128-bit/64-bit arithmetic in `mul_dbl` (589-597), `imul_dbl` (604-612), `div_dbl` (620-626, `v == 0 || u[1] >= v` exact unsigned `#DE` guard), and `idiv_dbl` (636-668, unsigned magnitude negation avoids C signed-overflow UB; `(u[0] << 1) != 0` handles `-2^63` quotient boundary).
- Checked `test_cc` (671-706, `(condition & 15) >> 1`), `ioport_access_check` (749-806, callers at `x86_emulate.c:1820,1862,2516` clamp `bytes` to 1/2/4 and `first_port` to 0..65535; `iobmp + first_port / 8 <= 0x11fff`; `((1 << bytes) - 1) << (first_port & 7) <= 1920`), `realmode_load_seg` (824, `(uint32_t)sel << 4`), and `protmode_load_seg` (887/1000 descriptor offsets `sel & 0xfff8` and `+ 8`, 20-bit limit shift `<< 12 | 0xfffu` at 1054-1056).
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `_decode_gpr` (1142-1145): explicitly masks `modrm_reg &= ARRAY_SIZE(byte_reg_offsets) - 1` as a nospec stand-in; non-legacy path delegates to `decode_gpr` (`x86_emulate.h:721`), which masks `modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1`.
- Checked `decode_vex_gpr` (1152): masks `~vex_reg` to 4 or 3 bits and calls `decode_gpr`.
- Checked `copy_REX_VEX` (81-82): `sse_prefix[(vex).pfx - 1]` is guarded by `if ( (vex).pfx )` where `vex.pfx` is a 2-bit bitfield; a mispredicted branch with `vex.pfx == 0` would read 1 byte before `sse_prefix` (adjacent static `.rodata` constant byte `pmov_convert_delta[5]`) into the local stub buffer without accessing secret data.
- Checked `_3dnow_table[16]` and `_3dnow_ext_table[16]`: 16-entry tables indexed by 4-bit nibbles.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles
- Confirmed no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in lines 1-1235; all guest memory accesses use `ops->read`, `ops->write`, `ops->cmpxchg`, or `ops->insn_fetch`.
- Checked `ioport_access_check` (773, 787): fetches 2-byte I/O map base at TSS+0x66 into local `iobmp`, then fetches 2 bitmap bytes into local `iobmp` and tests bits on the private stack copy.
- Checked `protmode_load_seg` (887, 1000, 1028): copies low 8 bytes into stack `desc` and (if `wide`) high 8 bytes into stack `desc_hi`, performs all privilege/type/present/reserved/canonical checks on those stack copies, and updates the Accessed/Busy flag via `ops->cmpxchg` comparing against stack `desc.b` (returning `X86EMUL_RETRY` on mismatch).
- Leads produced: none.

### (d) Locking, RCU, teardown races, use after free
- Checked all 22 functions in lines 1-1235: none acquire, release, or reorder spinlocks, RCU read locks, or domain/vCPU allocations; all operate on the current vCPU's emulation context and stack locals.
- Noted caller lock context for `LEAD X44-0077-01`: `ptwr_do_page_fault` (`pv/ro-page-fault.c:282`) holds `page_lock(page)` across `x86_emulate()` when `put_fpu()` dereferences NULL `ops->put_fpu`.
- Leads produced: none (lock issue is secondary to the NULL dereference in class f/j).

### (e) Reference counts
- Checked all 22 functions in lines 1-1235: none call `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant refcount helpers.
- Leads produced: none.

### (f) Error paths that leave state half-updated
- Checked every error/cleanup path across all 22 functions and macros:
  - `x86emul_get_fpu` (345-426) + `get_fpu` macro (`private.h:768`) + `put_fpu` (428-497): `get_fpu(type)` assigns `fpu_type = (type)` *before* `x86emul_get_fpu()` checks `ops->get_fpu` (353), `ops->put_fpu` (390), `CR4` (399-402), or `CR0.EM`/`CR0.TS` (413-421). On failure, `x86_emulate()` jumps to `done:` (8371-8372) and calls `put_fpu(X86EMUL_FPU_fpu, false, state, ctxt, ops)`. `put_fpu()` enters line 437 (`else if ( unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl )`) and calls `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` at line 493 without checking `ops->put_fpu != NULL` (and at line 436 without checking `ops->put_fpu != NULL`). On PV64 `ptwr_emulate_ops` / `mmio_ro_emulate_ops` / `mmcfg_intercept_ops` (`.get_fpu = NULL`, `.put_fpu = NULL`), this invokes a NULL function pointer in Ring 0. On HVM/PVH (`hvmemul_put_fpu`), `#NM` in `x86emul_get_fpu` or pre-stub failure in `x86emul_fpu` causes `put_fpu()` to overwrite guest `FIP`/`FDP`/`FOP` with the faulting instruction's state.
  - `realmode_load_seg` (809-828): updates `*sreg` only on `X86EMUL_OKAY`.
  - `protmode_load_seg` (836-1067): updates `*sreg` only after all descriptor checks and `cmpxchg` succeed; propagates `X86EMUL_RETRY` on `cmpxchg` failure.
  - `load_seg` (1070-1095): invokes `ops->write_segment` only when `!rc`.
  - `is_branch_step` (1169-1185): resets pending exception via `x86_emul_reset_event(ctxt)` if `read_msr` returns `X86EMUL_EXCEPTION`.
  - `adjust_bnd` (1187-1225): resets pending exception on `read_msr` failure; noted `int rc;` at line 1191 is left uninitialized if `ops->read_msr == NULL` after `ops->read_xcr != NULL` (not reachable in `r44` since every `x86_emulate_ops` defining `.read_xcr` also defines `.read_msr`).
- Leads produced: `X44-0077-01`.

### (g) Hypercall continuations and preemption
- Checked all 22 functions in lines 1-1235: none are hypercall handlers and none contain loops (all O(1) execution per call).
- Checked `get_rep_prefix` (518-541), `__put_rep_prefix` (543-557), `put_rep_prefix` (559-566), and `truncate_ea_and_reps` (569-582): single-step (`TF && !BTF`) forces `max_reps = 1`; `truncate_ea_and_reps` bounds each slice to prevent address wrap and callers return/retry between slices.
- Leads produced: none.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `#undef BUG` (`private.h:24`) and all `ASSERT` / `ASSERT_UNREACHABLE` sites in lines 1-1235 (`CONFIG_DEBUG` is disabled in `r44`):
  - Line 328 (`validate_far_branch`): `ASSERT(!ctxt->lma)` when `sizeof(ip) <= 4`; sole 4-byte caller is `IRET` (`2443`), guarded by `fail_if(!in_realmode(ctxt, ops))` (`2427`).
  - Line 354 (`x86emul_get_fpu`): `ASSERT(type != X86EMUL_FPU_none)`; all callers pass a concrete non-none enum value.
  - Lines 359, 1199 (`x86emul_get_fpu`, `adjust_bnd`): `ASSERT(!ctxt->event_pending)` on `read_xcr(0, ...)` failure; `x86emul_read_xcr(0)` always succeeds without raising an event.
  - Line 411 (`x86emul_get_fpu`): `ASSERT((cr0 & X86_CR0_PE) && !(ctxt->regs->eflags & X86_EFLAGS_VM))` for `type >= X86EMUL_FPU_ymm`; `decode.c:1126-1135` rejects VEX/EVEX in real and VM86 modes.
  - Lines 475, 478, 488 (`put_fpu`): `ASSERT_UNREACHABLE()` on unexpected `ea.mem.seg` or missing `read_segment` on HVM; `decode.c` only assigns user segments (`es`/`cs`/`ss`/`ds`/`fs`/`gs`) to `ea.mem.seg` and HVM always installs `hvmemul_read_segment`.
  - Line 1140 (`_decode_gpr`): `ASSERT(modrm_reg < ARRAY_SIZE(byte_reg_offsets))`, immediately followed by unconditional mask `modrm_reg &= ARRAY_SIZE(byte_reg_offsets) - 1` (line 1143) so release builds remain clamped.
- Leads produced: none.

### (i) Uninitialised data copied to a guest
- Checked `put_fpu` (439-443): `struct x86_emul_fpu_aux aux = { .ip = ..., .cs = ..., .op = ... };` zero-initializes all remaining fields (`dp`, `ds`, `dval`).
- Checked `protmode_load_seg` (845, 871, 1049-1057): `desc_hi = {}` zero-initialized; NULL selector path uses `memset(sreg, 0, sizeof(*sreg))` or `ops->read_segment`; normal path sets all `segment_register` fields (`base`, `attr`, `limit`, `sel`).
- Checked `realmode_load_seg` (821-825): populates `*sreg` via `ops->read_segment` before updating `sel` and `base`.
- Leads produced: none.

### (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `CONFIG_PV32` (off in `r44`) and 16/32/64-bit mode handling in `_register_address_increment` (285-296), `get_loop_count` (499-505), `put_loop_count` (507-516), `protmode_load_seg` (`wide` descriptor handling for Intel vs AMD in compatibility mode, lines 981-1019), `_decode_gpr` (1119-1146), and `decode_vex_gpr` (1148-1153).
- Checked all `struct x86_emulate_ops` tables across PV and HVM (`hvm_emulate_ops`, `hvm_emulate_ops_no_write`, `hvm_shadow_emulator_ops`, `priv_op_ops`, `ptwr_emulate_ops`, `mmio_ro_emulate_ops`, `mmcfg_intercept_ops`, `decode.c` local ops) against every `ops->` dereference in lines 1-1235. Found that PV `ptwr_emulate_ops`, `mmio_ro_emulate_ops`, and `mmcfg_intercept_ops` (and `hvm_shadow_emulator_ops` when shadow paging is enabled) omit `.get_fpu` and `.put_fpu`, while `.validate = pv_emul_is_mem_write` accepts x87 FPU memory stores, leading directly into the unchecked `ops->put_fpu` call in `put_fpu()` (`x86_emulate.c:493`).
- Checked cross-vCPU races: `protmode_load_seg` updates GDT/LDT Accessed/Busy bits with `ops->cmpxchg` and retries on mismatch; concurrent instruction-byte modification by a second vCPU in HVM/PVH was traced into `x86emul_get_fpu` and `adjust_bnd`.
- Leads produced: `X44-0077-01`.

### (k) XSM
- Confirmed `CONFIG_XSM` is disabled in `r44` (dummy policy); none of the 22 functions in lines 1-1235 invoke `xsm_*` hooks.
- Checked hypercall entry gate for the PV64 reachability path of `X44-0077-01`: `do_vm_assist()` (`xen/common/domain.c:2378-2390`) has no XSM or privilege check restricting `VMASST_TYPE_writable_pagetables` for PV64 domains.
- Leads produced: none.

### (l) Chunk's own XSA history (`xsa-history.tsv`)
- Reviewed all 18 XSAs listed for `xen/arch/x86/x86_emulate/x86_emulate.c` (`XSA-66`, `105`, `106`, `110`, `123`, `186`, `190`, `191`, `195`, `196`, `200`, `204`, `254`, `375`, `469`, `470`, `542`, `551`) and verified the fixes that landed inside lines 1-1235:
  - `XSA-110` (`1d68c1a70e`): `protmode_load_seg` CS privilege and `is_ret` checks (lines 906-935) remain intact.
  - `XSA-190` (`3ab81e0110`): `x86emul_get_fpu` `CR0.EM`/`CR0.TS`/`CR0.MP` checks (lines 413-421) remain intact and match Intel SDM Vol. 2A Table 2-18 (`CR0.EM=1` applies to x87 `#NM`, MMX `#UD`, and legacy SSE `#UD`, not VEX/EVEX).
  - `XSA-191` (`04beafa8e6`): `protmode_load_seg` NULL/non-present segment handling (lines 855-878, 973-979) remains intact.
  - `XSA-254` (`f9eb74789a`) and follow-up `645b8d48c7` ("x86emul: correct put_fpu()'s segment selector handling", 2025-01-08): `put_fpu()` was hardened for PV segment selectors (`is_pv_vcpu(current)` at lines 468-476), yet still failed to guard `ops->put_fpu` at lines 436 and 493 against NULL on PV emulation tables.
  - `XSA-542` (`VCVTPS2PH` missing `get_fpu()`): the exact same PV64 writable-pagetable path (`ptwr_emulate_ops` with `.validate = pv_emul_is_mem_write` and `.get_fpu = NULL`) also enters `fpu.c` -> `get_fpu(X86EMUL_FPU_fpu)` -> `put_fpu()` line 493 -> NULL function pointer call.
- Leads produced: `X44-0077-01`.
