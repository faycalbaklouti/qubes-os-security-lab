# Summary for XF44-0359 (chunk X44-0359)

- Chunk: `X44-0359` | tree `r44` | class `BOOT` (unchanged) | 623 lines | 14 functions
- Files: `xen/common/xz/crc32.c:1-49`, `xen/common/xz/dec_bcj.c:1-574`

## Counts

| Metric | Count |
|---|---:|
| Total functions | 14 |
| `unreachable` (boot only) | 9 |
| `not-built` (Qubes x86 `xen/.config`) | 5 |
| `clean` | 0 |
| `lead` (security) | 0 |
| `lead` (code-note) | 0 |
| Class changes | 0 |

## Verdict breakdown

- `unreachable` (9): `xz_crc32_init`, `xz_crc32`, `bcj_x86_test_msbyte`, `bcj_x86`, `bcj_apply`, `bcj_flush`, `xz_dec_bcj_run`, `xz_dec_bcj_create`, `xz_dec_bcj_reset` — all `static __init` in `common/unxz.init.o`, reachable only along `__start_xen() -> create_dom0() -> construct_dom0() -> pvh_load_kernel()/dom0_construct() -> bzimage_parse() -> decompress() -> unxz()` on the boot-time dom0 kernel image, then zeroed and unmapped in `init_done()`.
- `not-built` (5): `bcj_powerpc` (`CONFIG_PPC`), `bcj_ia64` (`CONFIG_IA64`), `bcj_arm` (`CONFIG_ARM`), `bcj_armthumb` (`XZ_DEC_ARMTHUMB` never defined), `bcj_sparc` (`CONFIG_SPARC`).
- Memory-safety audit across all 14 functions (built and unbuilt) found no defects.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0359 LEDGER.tsv`: `OK X44-0359 rows=14` (exit 0).
- `r43`, `r44`, and upstream `/srv/qubes-lab/repos/xen` are byte-identical for both files; `xsa-history.tsv` lists no XSAs for either file.

## Model record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0359--/2026-12-21T07-46-05-836Z_01a29790-998c-72c9-8d70-3073c85e5fb1.jsonl`
- Input/metadata inspection, reachability and class check, line-by-line memory-safety audit, ledger and report writing, ledger verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no fallback models used.
