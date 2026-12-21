# Summary for XF44-0073 (`X44-0073`)

- **Chunk:** `X44-0073` | tree `r44` (`Xen 4.22.0` + Qubes `main` patch queue) | class `G` | `xen/arch/x86/x86_emulate/decode.c:1-999`
- **Source review only:** no lab tests, no exploit/PoC code, no upstream posts or pushes.

## Function Counts

| Metric | Count | Functions |
|---|---:|---|
| Total functions in chunk | 6 | `x86_decode_insn`, `decode_disp8scale`, `decode_onebyte`, `decode_twobyte`, `decode_0f38`, `decode_0f3a` |
| `clean` | 3 | `decode_disp8scale`, `decode_onebyte`, `decode_0f3a` |
| `lead` | 3 | `x86_decode_insn`, `decode_twobyte`, `decode_0f38` |
| `unreachable` | 0 | — |
| `not-built` | 0 | — |
| Total leads in `FINDINGS.md` | 5 | `X44-0073-01` .. `X44-0073-05` |

## `scope.tsv` Reachability Correction

`scope.tsv` describes `xen/arch/x86/x86_emulate/decode.c` as reached by every HVM or PVH qube, omitting PV64 guests. Under Qubes OS defaults, every HVM qube runs a PV64 Linux stub domain (`qubes-core-admin/templates/libvirt/xen.xml:187-200`, `tools/libs/light/libxl_dm.c:2070,2082,2085`), which reaches `decode.c` via `pv_emulate_sw_interrupt()` (`xen/arch/x86/pv/emul-priv-op.c:1460` -> `x86_decode_insn()`), `pv_emulate_privileged_op()` (`emul-priv-op.c:1393` -> `x86_emulate()`), and `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287,408,412` -> `x86_emulate()`).

## Leads by Confidence / Ratings

### High defect, High trigger under Qubes defaults

1. **`X44-0073-01` — `xen/arch/x86/x86_emulate/decode.c:783` (and `decode.c:22-58`)** — *Known upstream (`XSA-551` / `CVE-2026-142568`), unpatched in `r44` and `r43`.*
   - `pv_emulate_sw_interrupt()` calls `x86_decode_insn()` with `ctxt.cpu_policy == NULL` and `ctxt.addr_size == 0`; neither `x86_decode_insn()` nor `x86emul_decode()` validates them in `r44`/`r43`. A single-vCPU PV64 guest (such as any Qubes HVM stub domain) executing `INT $vec` above 4 GiB triggers 32-bit `%rip` truncation in `pv_emul_virt_to_linear()`, feeds `F0 0F 20 C0` into `decode_twobyte()`, and dereferences `NULL` `ctxt->cpuid` at `decode.c:783` (ring-0 fatal page fault / Xen host panic).
   - Duplicate status: fixed upstream by `XSA-551` (`2bd1a40c2a34`, 2026-12-11) and already tracked as `11327-05` / `#11327`; still unpatched in both Qubes `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`).

2. **`X44-0073-02` — `xen/arch/x86/x86_emulate/decode.c:926`** — *New, unfixed in upstream Xen 4.23-unstable (`dev-qubes`), `r44`, and `r43`.*
   - For `F2 0F 38 F0` (`crc32b r/m8, r32/64`), `decode_0f38()` sets `ByteOp` on a `DstReg` instruction without setting `s->op_bytes = 1`. In `x86_emulate.c:1442`, `_decode_gpr()` decodes `modrm_reg` `4..7` (`%esp`/`%ebp`/`%esi`/`%edi`) without REX as 1-byte-offset `&_regs.{a,c,d,b}h`, and `x86_emulate.c:6867` sets `dst.bytes = 4` without recomputing `dst.reg = decode_gpr(&_regs, modrm_reg)`. Writeback (`x86_emulate.c:8312`) performs a misaligned 8-byte store (`*dst.reg`) overflowing 1 byte into the adjacent guest GPR in `struct cpu_user_regs` (C UB + two wrong guest GPRs corrupted; all 4 adjacent fields are other guest GPRs, so no hypervisor control fields are overwritten on x86-64). In addition, `switch (op_bytes)` at `x86_emulate.c:6868` never hits `case 1`, leaving `crc32b` dead code.
   - Triggerable directly from any HVM or PVH qube on any SSE4.2-capable CPU via an emulated MMIO read. (Non-security / guest-local impact on production non-UBSan x86-64 Xen; not queued as a security submission.)

### High defect, Low trigger under Qubes defaults

3. **`X44-0073-03` — `xen/arch/x86/x86_emulate/decode.c:826`** — *New, unfixed in upstream Xen 4.23-unstable (`dev-qubes`), `r44`, and `r43`.*
   - `decode_twobyte()` `case 0xae:` falls through into `case X86EMUL_OPC_VEX(0, 0xae):` without checking `!s->vex.pfx`, overwriting `s->op_bytes` from `8` to `4` and setting `DstImplicit|SrcMem` (`/2`) or `DstMem|SrcImplicit` (`/3`) for `F3 0F AE /2` (`WRFSBASE`) and `F3 0F AE /3` (`WRGSBASE`). This makes the 64-bit branch at `0fae.c:190` permanently unreachable (silently truncating 64-bit FS/GS base to 32 bits and skipping the canonical-address `#GP` check) and causes `WRGSBASE` to zero the upper 32 bits of its source GPR during writeback (`x86_emulate.c:8312`).
   - Low trigger under Qubes defaults because `WRFSBASE`/`WRGSBASE` are register-only (`mod=3`), execute natively without trapping to `x86_emulate()`, and `CONFIG_HVM_FEP` is disabled; guest-local impact only.

### Medium defect, Low trigger under Qubes defaults

4. **`X44-0073-04` — `xen/arch/x86/x86_emulate/decode.c:783`** — *Fixed upstream (`7d48ef45b6df`), present in `r44` and `r43`.*
   - `CR8_LEGACY` (`LOCK MOV CR`) unconditionally adds 8 to `s->modrm_reg` instead of requiring `s->modrm_reg == 0`, turning `LOCK MOV CR1..7` and `LOCK + REX.R + MOV CR` into CR indices `9..23` and returning `X86EMUL_UNHANDLEABLE` instead of `#UD`. No out-of-bounds array access occurs in `read_cr`/`write_cr` (all use `switch`), AMD/Hygon hosts only, guest-local impact.

### Low defect, Low trigger under Qubes defaults

5. **`X44-0073-05` — `xen/arch/x86/x86_emulate/decode.c:48`** — *New, unfixed in upstream Xen 4.23-unstable (`dev-qubes`), `r44`, and `r43`.*
   - In debug builds (`!defined(NDEBUG)`), `x86_decode_insn()` checks `if ( s->caller )` after `x86emul_decode()` has already wiped `s->caller` via `memset(s, 0, sizeof(*s))` (`decode.c:1015`), making the unreleased-state diagnostic dead code. Compiled out in Qubes release builds (`# CONFIG_DEBUG is not set`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0073 LEDGER.tsv`: `OK X44-0073 rows=6`.
- `LEDGER.times` records sequential UTC timestamps (`2026-12-21T01:18:37Z` through `2026-12-21T01:25:31Z`) as each function was read in source order.
- All 5 `## LEAD` headings in `FINDINGS.md` verified against `wave_status.py` parsing rules.

## Models Used (from session transcript)

- Source reading, caller/input tracing, `LEDGER.tsv` / `CHECKLIST.md` / `FINDINGS.md` / `SUMMARY.md` authoring, duplicate/variant/r43 checks: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, 100% of assistant turns; no refusal fallback triggered).
