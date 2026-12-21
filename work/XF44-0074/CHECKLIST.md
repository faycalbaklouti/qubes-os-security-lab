# Bug-Class Checklist: X44-0074

Chunk: `X44-0074` (`r44`, class `G`, `xen/arch/x86/x86_emulate/decode.c:1000-1928`, 929 lines, 1 function: `x86emul_decode` lines 1003-1928).

Scope note check (`scope.tsv`): `scope.tsv` describes `xen/arch/x86/x86_emulate/decode.c` as reached by HVM and PVH qubes only ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). That omits PV64 domains (Qubes OS Linux stub domains `*-dm` for HVM qubes such as `sys-net` and `sys-usb`), which directly reach `x86emul_decode()` via three PV64 paths: `do_general_protection()` -> `pv_emulate_sw_interrupt()` -> `x86_decode_insn()` (`emul-priv-op.c:1460`), `do_general_protection()` -> `pv_emulate_privileged_op()` -> `x86_emulate()` (`emul-priv-op.c:1393`), and `do_page_fault()` -> `pv_ro_page_fault()` -> `x86_emulate()` (`ro-page-fault.c:287`).

## a. Sizes, counts, and indices from a guest
- Checked `ctxt->addr_size / 8` initialization of `s->op_bytes`, `def_op_bytes`, `ad_bytes`, `def_ad_bytes` (`decode.c:1021-1029`), prefix XOR adjustments `def_op_bytes ^ 6` and `def_ad_bytes ^ (mode_64bit() ? 12 : 6)` (`decode.c:1037, 1042`), and immediate byte-width selection `switch ( bytes )` (`decode.c:1750-1779`). When caller `pv_emulate_sw_interrupt()` leaves `ctxt->addr_size == 0`, `def_op_bytes` and `def_ad_bytes` become `0`, `0x66`/`0x67` produce invalid size `6`, `SrcImm` fetches 0 bytes, and `decode.c:1120-1124` hits the invalid `def_ad_bytes` default branch. Produced: `X44-0074-01`.
- Checked all opcode table indices: `opcode_table[b]` (`decode.c:1084`), `twobyte_table[b]` (`decode.c:1089, 1095, 1209-1210, 1233-1234, 1328, 1526`), `ext0f38_table[b]` and `ext0f38_table[b ^ 0x30]` (`decode.c:1400-1420, 1568-1572, 1597`), `ext0f3a_table[b]` (`decode.c:1431, 1454, 1799-1802`), `ext8f08_table[b]` (`decode.c:1810-1815`), and `ext8f09_table[b]` (`decode.c:1601-1603`). All are `uint8_t` indices (0..255) into 256-entry tables (`b ^ 0x30` is restricted to `0x10..0x17` -> `0x20..0x27`).
- Checked XOP `xop_table` index (`decode.c:1118, 1252-1258`): `b == 0x8f && (s->modrm & 0x18)` guarantees `s->ext >= 8` (`ext_8f08`), and line 1252 bounds `s->ext < ext_8f08 + ARRAY_SIZE(xop_table)` (`< 11`), keeping `s->ext - ext_8f08` in `[0, 2]`.
- Checked `disp8scale` arithmetic across `ext_0f` (`decode.c:1327-1396`), `ext_0f38` (`decode.c:1407-1423`), `ext_0f3a` (`decode.c:1432-1455`), `ext_map5` (`decode.c:1526-1560`), `ext_map6` (`decode.c:1597`), and `decode_disp8scale()` (`decode.c:569-612`). All decrement paths (`0x78`/`0x79`, `0x5a`, `0x7a`, `0xe6` in `ext_0f`; `0x78`/`0x79`, `0x5a`, `0x5b` in `ext_map5`) operate on `d8s_vl` with `!s->evex.brs`, where `decode_disp8scale()` returns `4 + s->evex.lr` (`>= 4`), so `disp8scale` stays within `[0, 7]`. Both `1 << disp8scale` (`[1, 128]`) and `int8_t * (1 << disp8scale)` (`[-16384, 16256]`) at `decode.c:1670, 1732` cannot underflow or overflow. Note dead ternary branch `s->evex.brs ? 1 : ...` inside `if ( s->evex.pfx == vex_66 && !s->evex.brs )` at `decode.c:1556-1557` (benign because `decode_disp8scale()` already returns `1` for `brs == 1, w == 0`, and `w == 1` raises `#UD` in `x86_emulate.c:7783`).
- Checked `s->op_bytes = 16 << s->evex.lr` (`decode.c:1865, 1890`) when `s->evex.lr == 3` (`op_bytes = 128` > `sizeof(mmval_t)` = 64): audited every `goto simd_zmm`, `goto avx512f_no_sae`, `goto avx512f_all_fp`, and `init_evex` path in `x86_emulate.c`; every memory-accessing EVEX opcode validates `evex.lr` via `avx512_vlen_check()` or explicit `evex.lr` checks before reaching `ops->read`/`ops->write` on `mmvalp`.
- Checked `insn_fetch_bytes()` length check (`decode.c:616-625`): max single fetch is `8` bytes (`ad_bytes` in `decode_onebyte` `0xa0..0xa3`), `15 + 8 = 23 < 255`, so `(uint8_t)(s->ip - ctxt->regs->r(ip)) > MAX_INST_LEN` cannot wrap past 255.
- Checked 8-bit immediate sign extension (`decode.c:1771`): `s->imm1 = insn_fetch_type(int8_t)` sign-extends unsigned 8-bit immediates (including `INT $0x80..$0xff`). Fixed upstream in `aa6070d2c8` + `669be2d160`; in `r44` Qubes release builds (`CONFIG_DEBUG` off, `CONFIG_HVM_FEP` off), `hvm_inject_event()` truncates `event->vector` to `uint8_t` and `ASSERT(vector == event->vector)` compiles out.
- Checked 2-byte VEX (`0xc5`) in 16-bit protected mode (`decode.c:1144-1173`): leaves `s->op_bytes = 2` instead of `4` for non-`66` `vex_0f` opcodes with `simd_size == simd_none`; audited all such opcodes in `x86_emulate.c` (`0x50`, `0x77`, `0x90..0x93`, `0x98..0x99`, `0xae`, `0x41..0x4b`, `0x2a`, `0x2c..0x2f`) and confirmed each overrides `dst.bytes`/`op_bytes` or rejects `OP_MEM` before write.
- Leads produced: `X44-0074-01`.

## b. Guest-controlled array indices without nospec barriers
- Checked `opcode_table[b]`, `twobyte_table[b]`, `ext0f38_table[b]`, `ext0f38_table[b ^ 0x30]`, `ext0f3a_table[b]`, `ext8f08_table[b]`, `ext8f09_table[b]` (`decode.c:1084-1815`): all indexed by `uint8_t` (0..255) into 256-entry arrays (architecturally impossible to exceed bounds).
- Checked `xop_table` (`decode.c:1257`): explicitly uses `array_access_nospec(xop_table, s->ext - ext_8f08)`.
- Checked `decode_gpr()` calls (`decode.c:1693, 1713, 1719`): `decode_gpr()` (`x86_emulate.h:715`) uses a branchless power-of-two mask (`modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1`) with a `BUILD_BUG_ON` verifying power-of-two size.
- Leads produced: none.

## c. Guest memory double fetch and unchecked guest handles
- Checked all instruction fetches in `x86emul_decode()` (`decode.c:1034, 1088, 1098, 1103, 1115, 1155, 1180, 1204, 1254, 1273, 1667, 1670, 1673, 1683, 1697, 1728, 1732, 1735, 1771-1773, 1777`): all advance `s->ip` strictly monotonically through `insn_fetch_bytes()` (`ops->insn_fetch`) and store results in local/state fields without re-reading prior bytes.
- Checked how `ops->insn_fetch` interacts with `x86emul_decode()`'s `ctxt->addr_size`: in `pv_emulate_sw_interrupt()` (`emul-priv-op.c:1445-1460`), leaving `ctxt->addr_size == 0` causes `pv_emul_virt_to_linear()` (`emul-priv-op.c:599-603`) to truncate 64-bit `RIP >= 4 GiB` to `(uint32_t)*addr`, fetching a completely different guest address than the faulting `INT $N` instruction without needing a race. Produced: `X44-0074-01`.
- No `copy_from_guest`, `copy_to_guest`, or `guest_handle_okay` calls exist in `x86emul_decode()` (delegated to `ops->insn_fetch`).
- Leads produced: `X44-0074-01`.

## d. Locking, RCU, teardown races, and use-after-free
- Checked all state touched by `x86emul_decode()` (`decode.c:1003-1928`): operates purely on caller-provided `struct x86_emulate_state *s` (stack-allocated in `x86_emulate()`, per-CPU static in `x86_decode_insn()`), `ctxt` (current vCPU context), `ops`, and `static const` read-only tables. Takes no locks, does no dynamic allocation, and does not dereference cross-vCPU or RCU-protected objects.
- Checked `s->ea.reg = PTR_POISON` initialization (`decode.c:1018`) and `memset(s, 0, sizeof(*s))` (`decode.c:1015`): no stale pointers survive across calls.
- Leads produced: none.

## e. Reference counts
- Checked all paths in `decode.c:1003-1928`: no page, domain, or grant reference counts are acquired or released in `x86emul_decode()`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all `goto done` / early `return` paths (`decode.c:1027, 1124, 1136, 1182-1183, 1226, 1241, 1262, 1616, 1621, 1629, 1717, 1826, 1893, 1897`, plus `insn_fetch_bytes` error exits): callers `x86_emulate()` (`x86_emulate.c:1289`) and `x86_decode_insn()` (`decode.c:39`) immediately abort and discard `s` whenever `rc != X86EMUL_OKAY`.
- Checked missing `if ( rc ) goto done;` after `switch ( s->ext )` calls to `decode_onebyte`/`decode_twobyte`/`decode_0f38`/`decode_0f3a` (`decode.c:1784-1827`): verified every non-`OKAY` return path in `decode_onebyte` (`0x9a`, `0xea`, `0xa0..0xa3`, `0xb8..0xbf`, `0xc8`) and `decode_twobyte` (`0x78`, `0x20..0x23`) has `s->simd_size == simd_none` and `!evex_encoded()`, so lines 1829-1924 cannot reach `generate_exception_if` at lines 1893/1897 or overwrite `rc` or double-inject `ctxt->event`.
- Checked `decode.c:1136`: missing `s->lock_prefix` check on VEX/XOP/EVEX allows `x86emul_decode()` to return `X86EMUL_OKAY` with `s->lock_prefix = true` for `LOCK` + VEX/XOP/EVEX, leading to premature `SrcMem` reads before `#UD` in `x86_emulate.c:1352-1365` and full execution of `LOCK CMPccXADD` at `x86_emulate.c:6830-6837`. Produced: `X44-0074-02`.
- Leads produced: `X44-0074-02`.

## g. Hypercall continuations, preemption, and unbounded loops
- Checked the sole loop in `x86emul_decode()`: the prefix loop (`decode.c:1032-1077`). Each iteration fetches 1 byte via `insn_fetch_type(uint8_t)` (`decode.c:1034`), which increments `s->ip` by 1 and exits with `#GP(0)` once `(uint8_t)(s->ip - ctxt->regs->r(ip)) > MAX_INST_LEN` (`15`), bounding the loop to at most 16 iterations. No continuations or unbounded work exist.
- Leads produced: none.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths
- Checked `ASSERT(ops->insn_fetch)` (`decode.c:1013`): all callers set `.insn_fetch`.
- Checked `ASSERT(s->op_bytes == def_op_bytes)` (`decode.c:1141`): guaranteed after `generate_exception_if(s->rex_prefix || s->vex.pfx, X86_EXC_UD)` because `0x66` always leaves `s->vex.pfx != 0` and `REX_W` requires `s->rex_prefix != 0`.
- Checked `ASSERT_UNREACHABLE()` at `decode.c:1123` (`switch ( def_ad_bytes ) default:`): REACHABLE via `pv_emulate_sw_interrupt()` where `ctxt->addr_size == 0` -> `def_ad_bytes == 0` (panics debug builds in `r44`, returns `X86EMUL_UNHANDLEABLE` in release `r44`; is a hard release-build `BUG()` in `r43` at `decode.c:1122`). Produced: `X44-0074-01`.
- Checked `ASSERT_UNREACHABLE()` at `decode.c:1615` and `1825` (`switch ( s->ext ) default:`): unreachable because lines 1090-1108 and 1201-1263 restrict `s->ext` to the exact 9 handled enumerators.
- Checked `ASSERT(!ctxt->event_pending)` in `x86_emul_hw_exception()` (`x86_emulate.h:813`): `init_context(ctxt)` clears `event_pending` before `x86emul_decode()`, and all `generate_exception_if()` calls immediately `goto done`.
- Checked `s->imm1` sign-extension of `INT $0x80..$0xff` (`decode.c:1771`): triggers debug-only `ASSERT(vector == event->vector)` in `hvm_inject_event()` (`hvm.c:1774`) under `hvm_fep` (`CONFIG_DEBUG` and `CONFIG_HVM_FEP` both off in Qubes; fixed upstream in `aa6070d2c8`).
- Leads produced: `X44-0074-01`.

## i. Uninitialised data copied to a guest
- Checked `decode.c:1003-1928`: `x86emul_decode()` starts with `memset(s, 0, sizeof(*s))` (`decode.c:1015`) and never copies data to a guest; it only reads instruction bytes and populates `s` and `ctxt->opcode` / `ctxt->event`.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Checked 16-bit/32-bit/64-bit mode handling across `decode.c:1021-1029, 1042, 1048, 1067, 1120-1199, 1626-1738, 1757, 1802, 1812`:
  - Checked PV64 vs HVM/PVH caller initialization differences: HVM/PVH callers (`hvm_emulate_init_once` + `hvm_emulate_init_per_insn`) initialize `cpu_policy` and `addr_size`, whereas PV64 `pv_emulate_sw_interrupt()` omits both (`emul-priv-op.c:1445-1460`) and PV32 `pv_emulate_gate_op()` omits `cpu_policy` (`emul-gate-op.c:167`, unreachable under Qubes because `CONFIG_PV32` is off). Produced: `X44-0074-01`.
  - Checked non-64-bit EVEX decoding at `decode.c:1170-1189`: `decode.c:1172` sets `s->vex.b = 1` and `decode.c:1186` sets `s->evex.R = 1`, while leaving `s->evex.RX` (`EVEX.V'`) untouched so `TwoOp` `#UD` checks at `x86_emulate.c:8166` still work (per commit `5d91b689dd`). However, `copy_EVEX()` (`x86_emulate.c:99-106`) only sets `(evex).reg |= 8` when `!mode_64bit()` and omits `(evex).RX = 1`, so 3-operand EVEX instructions executed by a 32-bit HVM/PVH guest (or 32-bit compat task) with `EVEX.V' == 0` read `ZMM16..ZMM23` in Xen's 64-bit stub instead of `ZMM0..ZMM7`. Produced: `X44-0074-03`.
  - Checked `four_op` `s->imm1 &= 0x7f` in `!mode_64bit()` (`decode.c:1802-1803, 1812-1813`) and `vSIB` `s->sib_index` masking (`decode.c:1689-1690`): both properly suppress bit 4 / bit 7 outside 64-bit mode.
  - Checked cross-vCPU modification: `x86emul_decode()` holds no shared mutable state and fetches sequentially; `pv_emulate_sw_interrupt()` triggers the `cpu_policy == NULL` crash even on a single vCPU via 32-bit `RIP` truncation.
- Leads produced: `X44-0074-01`, `X44-0074-03`.

## k. XSM checks
- Checked `decode.c:1003-1928`: `x86emul_decode()` is a pure instruction decoder invoked during guest fault/VM-exit emulation and performs no privileged hypercall or cross-domain operations requiring `xsm_*` checks. Under Qubes defaults XSM is disabled (dummy policy).
- Leads produced: none.

## l. Chunk XSA history (`XSA-551` on `decode.c`)
- Checked `xsa-history.tsv`: `xen/arch/x86/x86_emulate/decode.c` lists `XSA-551` (`2bd1a40c2a34`, CVE-2026-142568, published 2026-12-11; upstream patch `xsa551-4.20.patch` / `59d66861d599`).
- Verified against `r44` (`decode.c:1013-1029`, `pv/emul-priv-op.c:1441-1477`, `pv/emul-gate-op.c:163-205`, `pv/ro-page-fault.c:415-435`) and `r43`: **XSA-551 is NOT applied in either `r44` (`qubes-vmm-xen main` 4.22.0-1) or `r43` (`qubes-vmm-xen release4.3` 4.19.6-9)**, nor in `/srv/qubes-lab/repos/xen` (`dev-qubes` `119f9b8f47`).
- Audited the XSA-551 fix (`xsa551-4.20.patch`) for completeness across all `x86_decode_insn()` and `x86_emulate()` callers in `r44`:
  - `hvm_emulate_init_once()` + `hvm_emulate_init_per_insn()` (`hvm/emulate.c:2928-2970`): sets both `cpu_policy` and `addr_size` in `{16, 32, 64}`.
  - `shadow_init_emulation()` (`mm/shadow/hvm.c:310-338`, not built in Qubes): sets both `cpu_policy` and `addr_size` in `{16, 32, 64}`.
  - `pv_emulate_privileged_op()`, `pv_emulate_sw_interrupt()`, `pv_emulate_gate_op()`, and `pv_ro_page_fault()`: all four are updated by XSA-551, and XSA-551 adds `ASSERT(ctxt->addr_size == 64 || ctxt->addr_size == 32 || ctxt->addr_size == 16); ASSERT(ctxt->cpu_policy);` to `x86emul_decode()` (`decode.c:1022`). No other callers of `x86emul_decode()`, `x86_decode_insn()`, or `x86_emulate()` exist in `xen/`.
- Checked adjacent `x86_emulate` XSAs (`XSA-469`, `XSA-470`, `XSA-542`) for similar patterns in `decode.c:1003-1928`: `XSA-469` (stub `place_ret`), `XSA-470` (`get_stub`), and `XSA-542` (`get_fpu` missing on `vcvtps2ph`) are execution-phase stub issues not applicable to `x86emul_decode()`.
- Leads produced: `X44-0074-01`.
