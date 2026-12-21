# Bug-Class Checklist for X44-0073 (`xen/arch/x86/x86_emulate/decode.c:1-999`, tree `r44`)

Scope note cross-check against `scope.tsv`: `scope.tsv` lists `decode.c` as class `G` reached by every HVM or PVH qube, but omits PV64 guests. Under Qubes OS defaults, every HVM qube runs a PV64 Linux stub domain, which also reaches `decode.c` via `pv_emulate_sw_interrupt()` (`xen/arch/x86/pv/emul-priv-op.c:1460` -> `x86_decode_insn()`), `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1393` -> `x86_emulate()`), and `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287,408,412` -> `x86_emulate()`).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked static tables `opcode_table[256]` (`decode.c:60-188`), `twobyte_table[256]` (`decode.c:190-311`), `ext0f38_table[256]` (`decode.c:318-451`), `ext0f3a_table[256]` (`decode.c:453-526`), `ext8f08_table[256]` (`decode.c:534-550`), and `ext8f09_table[256]` (`decode.c:552-567`): all indexed by `uint8_t` (0..255); all bitfield widths (`size:4`, `d8s:4`, `simd_size:5`) fit every assigned enum value (`simd_opsize` 0..9, `disp8scale` 0..11). Checked `xop_table[3]` (`decode.c:528-532`): bounded by `ARRAY_SIZE(xop_table)` at `decode.c:1252`.
- Checked `decode_disp8scale()` (`decode.c:569-612`): `scale < d8s_vl` returns `scale` (`0..4`), `d8s_bw` returns `0..1`, `d8s_dq`/`d8s_dq64`/scalar return `1..3`, and `4 + s->evex.lr - (scale - d8s_vl)` evaluates to `1..7` for `lr` in `0..3` and `scale` in `8..11`; no underflow or excessive shift at `decode.c:1670,1732`.
- Checked `insn_fetch_bytes(_size)` (`decode.c:615-625`): `_x` is 8-byte `unsigned long`; direct callers `decode_onebyte:676` (`s->op_bytes`) and `decode_onebyte:684` (`s->ad_bytes`) pass at most 8 bytes (0 or 6 under uninitialized `addr_size == 0`, 2/4/8 otherwise), and `(uint8_t)(s->ip - ctxt->regs->r(ip)) > MAX_INST_LEN` cannot wrap modulo 256 because each fetch adds at most 8 bytes (max 15 + 8 = 23).
- Checked `decode_onebyte()` (`decode.c:687-691`) `0xb8..0xbf` and unsigned 8-bit immediates (`0xc0`, `0xc1`, `0xcd`, `0xd4`, `0xd5`, `0xe4..0xe7`): `x86emul_decode:1771-1773` sign-extends immediates (`int8_t`/`int32_t`). Checked `x86_emulate.c:2406` (`INT $imm8` -> `ctxt->event.vector = imm1`) and `hvm_inject_event()` (`hvm.c:1770-1774`): `hvm_inject_event` truncates to `uint8_t` in release builds (`CONFIG_DEBUG=n`; debug-only `ASSERT(vector == event->vector)` fixed upstream in `aa6070d2c8` and `669be2d160`).
- Checked `decode_twobyte()` (`decode.c:783-786`): `s->modrm_reg += 8` adds 8 even when `REX.R` already set bit 3 (`s->modrm_reg` in `8..15`), producing CR index `16..23`, or shifts `CR1..CR7` to `9..15`.
- Checked `decode_twobyte()` (`decode.c:826-842`): missing `!s->vex.pfx` check before `case 0xae:` fallthrough overwrites `s->op_bytes` from `8` to `4` for `F3 48 0F AE /2` (`WRFSBASE`) and `F3 48 0F AE /3` (`WRGSBASE`), truncating 64-bit FS/GS base to 32 bits and clobbering upper 32 bits of the source GPR on `WRGSBASE`.
- Checked `decode_0f38()` (`decode.c:925-929`): `F2 0F 38 F0` (`crc32b r/m8, r32/64`) sets `ByteOp` on `DstReg` without setting `s->op_bytes = 1`; combined with `x86_emulate.c:1442,6867,8312`, `dst.reg` points to 1-byte-offset `&_regs.{a,b,c,d}h` for `modrm_reg` 4..7 without REX and writeback stores 8 bytes (`*dst.reg`), overflowing 1 byte into the adjacent register in `struct cpu_user_regs`, while `switch (op_bytes)` never hits `case 1`.
- Leads produced: `X44-0073-02`, `X44-0073-03`, `X44-0073-04`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 6 functions in `decode.c:1-999`: none perform array indexing on guest values.
- Checked all static tables defined in `decode.c:60-567`: the six 256-entry tables are indexed in `x86emul_decode()` by `uint8_t b` (all 256 values in bounds, no out-of-bounds speculation possible); `xop_table[3]` (`decode.c:528-532`) is indexed via `array_access_nospec(xop_table, s->ext - ext_8f08)` at `decode.c:1257`.
- Leads produced: none.

## c. Double fetch, use-after-check without private copy, and unchecked guest handles
- Checked `x86_decode_insn()` (`decode.c:22-58`), `insn_fetch_bytes()` (`decode.c:615-625`), `decode_onebyte()` (`decode.c:676-677,684,690,694`), and `decode_twobyte()` (`decode.c:765-766`): each instruction byte offset is fetched once during decode into local `_x` or `s->*` fields.
- Checked both built `insn_fetch` callbacks passed to `x86_decode_insn()`: `hvmemul_insn_fetch()` (`hvm/emulate.c:1429-1473`) caches bytes per instruction in `hvmemul_ctxt->insn_buf[]`; `pv/emul-priv-op.c:insn_fetch()` (`emul-priv-op.c:1307-1337`) calls `pv_emul_virt_to_linear()` and `__copy_from_guest_pv()`. Because `pv_emulate_sw_interrupt()` leaves `ctxt.ctxt.addr_size == 0`, `pv_emul_virt_to_linear()` (`emul-priv-op.c:599-604`) truncates 64-bit `%rip` to 32 bits against `limit = ~0UL`, fetching attacker-controlled bytes from `(uint32_t)rip` instead of the faulting `INT $n` address without even needing a concurrent vCPU race.
- Leads produced: `X44-0073-01`.

## d. Locking, RCU, per-CPU reentrancy, vCPU/domain teardown races, and use-after-free
- Checked per-CPU `static DEFINE_PER_CPU(struct x86_emulate_state, state)` in `x86_decode_insn()` (`decode.c:28-29,48-55`) and all built callers (`svm_get_insn_len`, `svm_get_task_switch_insn_len`, `pv_emulate_sw_interrupt`): all execute synchronously on the current vCPU in non-preemptible exit/fault context and call `x86_emulate_free_state()` before returning; no IRQ/NMI/softirq handler calls `x86_decode_insn()`.
- Checked debug-build leak guard at `decode.c:48-54`: `x86emul_decode()` at `decode.c:38` invokes `memset(s, 0, sizeof(*s))` (`decode.c:1015`), zeroing `s->caller` before `if ( s->caller )` at `decode.c:48` runs.
- Checked remaining 5 functions (`decode_disp8scale`, `decode_onebyte`, `decode_twobyte`, `decode_0f38`, `decode_0f3a`): stateless helpers operating solely on caller-owned `s`, `ctxt`, `ops`.
- Leads produced: `X44-0073-05`.

## e. Reference counts
- Checked `decode.c:1-999`: no page, domain, or grant reference counts are acquired or released in this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `x86_decode_insn()` (`decode.c:36-40`): `init_context(ctxt)` clears `ctxt->retire` and resets `ctxt->event` before `x86emul_decode()`; on `rc != X86EMUL_OKAY`, returns `ERR_PTR(-rc)` without setting `s->caller`. Verified `decode.c` only returns non-negative `X86EMUL_*` codes (`0..7`), so `ERR_PTR(-rc)` is always recognized by `IS_ERR_OR_NULL()`.
- Checked `decode_onebyte()` (`decode.c:674-695,729-730`) and `decode_twobyte()` (`decode.c:765-766,791,894-895`): every `insn_fetch_bytes`/`generate_exception_if` error jumps to `done` and returns `rc`; `x86_emulate.h:581-584` defines `ctxt->opcode` and `ctxt->retire` valid only on `X86EMUL_OKAY`.
- Checked `decode_0f38()` and `decode_0f3a()`: always return `X86EMUL_OKAY` with no error paths.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked `decode.c:1-999`: no loops, no hypercall continuations, and instruction decoding is strictly bounded to `MAX_INST_LEN` (15 bytes) by `insn_fetch_bytes()` (`decode.c:618-620`).
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `private.h:24-25`: `#undef BUG` prevents `BUG()` use in `x86_emulate/`.
- Checked `decode_disp8scale()` `ASSERT_UNREACHABLE()` (`decode.c:604`): verified every table entry with `simd_128` (`twobyte_table[0xd1..0xd3,0xe1..0xe2,0xf1..0xf3]`, `ext0f38_table[0x1a,0x5a]`, `ext0f3a_table[0x18,0x19,0x38,0x39]`) specifies explicit `d8s = 4 < d8s_vl`, and `ext0f38` `b ^ 0x30` (`b` in `0x10..0x17`) never has `simd_128`; unreachable.
- Checked `decode_twobyte()` `ASSERT(s->ea.type == OP_REG)` (`decode.c:790`): guaranteed for legacy `0x20..0x23` because `twobyte_table[0x20..0x23]` all set `ModRM` and `x86emul_decode:1341-1350,1619-1624` unconditionally force `s->modrm_mod = 3` and `s->ea.type = OP_REG`.
- Checked ring-0 NULL pointer dereference (host panic under SMAP): `decode_twobyte()` (`decode.c:783`) calls `vcpu_has_cr8_legacy()` (`ctxt->cpuid->extd.cr8_legacy`) with `ctxt->cpuid == NULL` when called from `pv_emulate_sw_interrupt()` via `x86_decode_insn()` (`decode.c:22-58`), which lacks validation of `ctxt->cpu_policy` and `ctxt->addr_size`.
- Checked `decode_onebyte:707,715` and `decode_twobyte:848` (`amd_like(ctxt)` -> `ctxt->cpu_policy->x86_vendor`): masked when `addr_size == 0`, but would also dereference NULL `ctxt->cpu_policy` if a caller set `addr_size = 64` without setting `cpu_policy`.
- Leads produced: `X44-0073-01`.

## i. Uninitialized data copied to a guest
- Checked `decode.c:1-999`: no data is copied to guest memory; `x86emul_decode:1015` zeroes `*s` via `memset(s, 0, sizeof(*s))` and `init_context()` zeroes output fields in `ctxt`.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Compared all callers of `x86_decode_insn()` and `x86_emulate()` across HVM/PVH (`hvm_emulate_init_once`/`hvm_emulate_init_per_insn`), PV64 priv-op (`pv_emulate_privileged_op`), PV64 ro-page-fault (`pv_ro_page_fault`), PV64 softint (`pv_emulate_sw_interrupt`), and PV32 gate-op (`pv_emulate_gate_op`, not built since `CONFIG_PV32=n`).
- HVM/PVH and `pv_emulate_privileged_op` initialize both `ctxt.cpu_policy` and `ctxt.addr_size`; `pv_emulate_sw_interrupt()` omits both (`cpu_policy = NULL`, `addr_size = 0`), causing 64-bit `%rip` truncation in `pv_emul_virt_to_linear()` and NULL dereference at `decode.c:783` on PV64 guests (including 32-bit compat mode in a PV64 guest with a racing vCPU).
- Noted variant in `pv_emulate_gate_op()` (`emul-gate-op.c:167,205`, not built under Qubes `CONFIG_PV32=n`): also leaves `ctxt.ctxt.cpu_policy == NULL`.
- Leads produced: `X44-0073-01`.

## k. XSM checks
- Checked `decode.c:1-999`: pure instruction decoding layer; performs no privileged operations requiring XSM checks.
- Leads produced: none.

## l. Chunk's own XSA history (`XSA-551`)
- Inspected `xsa-history.tsv`: `decode.c` was touched by `XSA-551` (`CVE-2026-142568`, commit `2bd1a40c2a34`, published 2026-12-11).
- Inspected `xsa551.patch` and `xsa551-4.20.patch`: upstream fixed `pv_emulate_sw_interrupt()`, `pv_emulate_gate_op()`, `pv_emulate_privileged_op()`, and `pv_ro_page_fault()` to always set `cpu_policy` and valid `addr_size`, and added `ASSERT(ctxt->addr_size == 64 || 32 || 16); ASSERT(ctxt->cpu_policy);` in `x86emul_decode()`.
- Verified that `XSA-551` is **not yet applied** in `r44` (`xen-4.22.0-1`) or `r43` (`xen-4.19.6-9`) (or `/srv/qubes-lab/repos/xen` `dev-qubes`), leaving `decode.c:22-58,783` vulnerable to the exact `XSA-551` crash in both Qubes trees. Checked all remaining `x86_decode_insn()` and `x86_emulate()` callers in `r44` (`svm_get_insn_len`, `svm_get_task_switch_insn_len`, `hvm_emulate_one`, `pv_emulate_privileged_op`, `pv_ro_page_fault`, `shadow/multi.c` [not built]): once `XSA-551` is applied, all built callers initialize `cpu_policy` and `addr_size`.
- Leads produced: `X44-0073-01`.
