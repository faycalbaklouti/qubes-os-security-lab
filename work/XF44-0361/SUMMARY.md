# Summary for XF44-0361 (chunk X44-0361)

- Chunk: `X44-0361` | tree `r44` | class `BOOT` (unchanged) | 1,041 lines | 21 functions
- Files: `xen/common/xz/dec_stream.c:1-837` (15 functions), `xen/common/xz/lzma2.h:1-204` (6 functions)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 21 |
| `unreachable` (boot only) | 20 |
| `not-built` (`XZ_DEC_ANY_CHECK` unset) | 1 |
| `clean` | 0 |
| `lead` (security) | 0 |
| `lead` (code-note) | 0 |
| Class changes | 0 |

## Verdict breakdown

- `unreachable` (20): `fill_temp`, `dec_vli`, `dec_block`, `index_update`, `dec_index`, `crc32_validate`, `dec_stream_header`, `dec_stream_footer`, `dec_block_header`, `dec_main`, `xz_dec_reset`, `xz_dec_run`, `xz_dec_init`, `xz_dec_end` (`dec_stream.c`), and `lzma_state_literal`, `lzma_state_match`, `lzma_state_long_rep`, `lzma_state_short_rep`, `lzma_state_is_literal`, `lzma_get_dist_state` (`lzma2.h`). All are `static`/`static inline` `__init` functions in `common/unxz.init.o`, reached only during dom0 kernel decompression at boot and unmapped in `init_done()`.
- `not-built` (1): `check_skip` (`dec_stream.c:370-383`, guarded by `#ifdef XZ_DEC_ANY_CHECK`, never defined in Xen).
- Line-by-line memory-safety audit across all 21 functions found no defects.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0361 LEDGER.tsv`: `OK X44-0361 rows=21` (exit 0), verified locally and on `aws`.
- `r43`, `r44`, and `/srv/qubes-lab/repos/xen` are byte-identical for both files; `xsa-history.tsv` records no XSAs for either file.

## Model record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0361--/2026-12-21T07-51-32-696Z_01a29795-9658-7012-be45-f735aebb7950.jsonl`
- Input/metadata inspection, reachability and class check, line-by-line memory-safety audit, ledger and deliverable writing, ledger verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no fallback models used.
