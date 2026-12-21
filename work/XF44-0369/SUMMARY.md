# Summary — XF44-0369 (`xen/crypto/vmac.c:1-1090`)

## Scope

- **Chunk:** `X44-0369`
- **Tree:** `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 0 Qubes patches touching `xen/crypto/vmac.c`)
- **File and span:** `xen/crypto/vmac.c:1-1090` (1,090 lines, 11 functions: 6 `built=yes`, 5 `built=no`)
- **Setup class:** `BOOT`
- **Verified class:** `D0` for all 6 compiled functions (`6` class changes `BOOT -> D0`, `0` moved to `G`); the remaining `5` functions are not built on x86_64 (`not-built`).
- **`r43` and upstream comparison:**
  - `xen/crypto/vmac.c` in `r44` is byte-identical (`diff` empty) to newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`); `xen/include/crypto/vmac.h` differs upstream only in commit `25055cde91` (`(const u8 *)(user_key)` in `aes_key_setup`).
  - `r43` (`xen/crypto/vmac.c:1-1160`) differs from `r44` only in `GET_REVERSED_64` -> `bswap64` cleanup, macro parameter bracketing, `vhash_update` parameter syntax (`*m` -> `m[]`), and `vmac_set_key` `union` cleanup. `vhash_update()` has the identical bug and identical compiled machine code in `build-r43/xen/xen-syms` (`ffff82d0403586d0`).

## Counts

- **Total functions:** `11` (`built=yes`: `6`, `built=no`: `5`)
- **`clean`:** `0`
- **`lead`:** `1` (`vhash_update` — `code-note`, dom0 only, not security)
- **`unreachable`:** `5` (`vhash_abort`, `l3hash`, `vhash`, `vmac`, `vmac_set_key` — dom0 only under Intel TXT `tboot` S3 suspend/resume)
- **`not-built`:** `5` (`nh_16_func`, `poly_step_func` lines 411-531, `poly_step_func` lines 558-624, `prime`, `main`)
- **Class changes:** `6` (`BOOT -> D0`; `0` moved to `G`)
- **Leads filed:** `1` (`0` security, `1` `code-note`)

## Leads

| Lead ID | Location | Kind | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0369-01` | `xen/crypto/vmac.c:722` | `code-note` (`D0`) | `medium` | `low` | `vhash_update()` takes 32-bit `unsigned int mbytes` (silently truncating 64-bit `size_t` `frame_table` chunk lengths `>= 4 GiB` from `tboot_gen_frametable_integrity()` at `>= 512 GiB` contiguous PDX RAM) and omits an `i == 0` guard before `i--` on the first block, underflowing `int i` to `-1` and reading `~512 GiB` sequentially out of bounds until a ring-0 `#PF`. |

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0369 LEDGER.tsv`: `OK X44-0369 rows=11` (exit code 0)
- `FINDINGS.md` lead header checked against `wave_status.py`'s `LEAD_RE` (`^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|`).
- Disassembly verified in `build-r44/xen/xen-syms` (`vhash_update` at `ffff82d040360100`, `tboot_gen_frametable_integrity` at `ffff82d040357170`) and `build-r43/xen/xen-syms` (`vhash_update` at `ffff82d0403586d0`).

## Model Record (from session transcript)

- **Session transcript:** `/root/.omo/agent/sessions/--srv-lanes-XF44-0369--/2026-12-21T07-58-24-741Z_01a2979b-dfe5-7571-9ee7-0c7b46ee46f6.jsonl`
- **All steps (caller/XSM tracing, class check, per-function source review, `xen-syms` disassembly check, upstream/`r43`/XSA/tracker duplicate and variant checks, `LEDGER.tsv`/`LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
