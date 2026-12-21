# Summary — XF44-0357 (Chunk X44-0357)

## Scope

- Chunk: `X44-0357` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, initial class `BOOT`, 1,488 lines, 43 functions)
- Files:
  - `xen/common/pdx.c:1-540` (14 functions)
  - `xen/common/percpu.c:1-123` (6 functions)
  - `xen/common/unlz4.c:1-166` (1 function)
  - `xen/common/unlzma.c:1-659` (22 functions)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 43 |
| `clean` | 1 (`__mfn_valid`, moved `BOOT -> G`) |
| `lead` (ledger rows, all boot-only `code-note`) | 6 (covering 5 leads in `FINDINGS.md`) |
| `unreachable` | 33 |
| `not-built` | 3 (`CONFIG_PDX_MASK_COMPRESSION` variants in `pdx.c`) |
| Guest-reachable security leads | 0 |
| `code-note` leads (`FINDINGS.md`) | 5 |
| Class changes (`CLASS.md`) | 7 (1 `BOOT -> G`, 6 `BOOT -> D0`) |

## Class Changes

- `BOOT -> G` (1): `xen/common/pdx.c:__mfn_valid` (reached via `mfn_valid()` macro at ~205 runtime call sites on guest-controlled MFNs; audited against bug classes `a`–`l` and found `clean`).
- `BOOT -> D0` (6): `xen/common/pdx.c:set_pdx_range`, `xen/common/pdx.c:pdx_is_region_compressible` (lines 321-328, offset compression) via dom0 `do_platform_op(XENPF_mem_hotadd)`; and `xen/common/percpu.c:init_percpu_area`, `_free_percpu_area`, `free_percpu_area`, `cpu_percpu_callback` via dom0 `do_platform_op` (`XENPF_cpu_online`/`XENPF_cpu_offline`/`XENPF_core_parking`/`XENPF_enter_acpi_sleep`) and `do_sysctl` (`XEN_SYSCTL_cpu_hotplug`).
- Unchanged `BOOT` (36): 8 built `__init` functions and 3 `not-built` mask-compression functions in `pdx.c`, 2 `__init` functions in `percpu.c`, and all 23 `.init.o` functions in `unlz4.c` and `unlzma.c` (MiniOS `xg_dom_decompress_unsafe_*` wrappers are not built in Linux dom0 `libxenguest`).
- Non-memory-safety boot note: `xen/common/pdx.c:pfn_pdx_compression_setup` (`:391`) truncates `ranges[i - 1].pages` when merging a firmware SRAT range contained inside the previous range (fixed upstream in commit `c161c11875`; causes `srat_parse_regions` to disable PDX compression rather than causing memory corruption).

## Leads

All 5 leads in `FINDINGS.md` are boot-only `code-note` memory-safety bugs (0 security issues under the Qubes OS threat model). In `LEDGER.tsv`, 6 functions carry verdict `lead` (`unlz4` covers leads `01` and `02`; `rc_read`, `peek_old_byte`, `write_byte`, `process_bit1`, and `unlzma` cover leads `03`–`05`):

| Lead ID | Location | Classification | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0357-01` | `xen/common/unlz4.c:38` | `code-note` | high | low | Short/NULL input underflow in `in_len -= 4` before `get_unaligned_le32(input + in_len)` and unchecked input reads in chunk loop |
| `X44-0357-02` | `xen/common/unlz4.c:119` | `code-note` | high | low | Missing `out_len` decrement in final-chunk `else` branch causes multi-chunk output buffer overflow |
| `X44-0357-03` | `xen/common/unlzma.c:292` | `code-note` | high | low | Missing `IS_REP` distance validation (`wr->buffer[-1]` underflow) and `dict_size`/`bufsize` mismatch heap OOB read in `peek_old_byte` |
| `X44-0357-04` | `xen/common/unlzma.c:85` | `code-note` | medium | low | `rc_read` sets `buffer_end = buffer - 1` after non-fatal EOF error and callers read `*rc->ptr++` / proceed past truncated header without checking `buffer_size <= 0` |
| `X44-0357-05` | `xen/common/unlzma.c:310` | `code-note` | high | low | `unlzma` and `write_byte` trust untrusted 64-bit `header.dst_size` without an output capacity bound, allowing OOB writes past `output` |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0357 LEDGER.tsv`: `OK X44-0357 rows=43` (exit 0).
- `LEDGER.times`: 43 timestamped lines matching source order.
- `FINDINGS.md` `## LEAD` headers verified against `wave_status.py` lead header parser.
- Duplicate search completed against newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`), `r43`, `/srv/lanes/xenwave/xsa-history.tsv`, and `/srv/qubes-lab/tracker` (Advisories 37 and 45).

## Models used (from session transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF44-0357--/2026-12-21T07-45-58-125Z_01a29790-7b6d-723b-b411-f69f4b984cbf.jsonl`):

| Step | Model |
|---|---|
| Class check, source audit, caller/invariant tracing, and G-class bug-class pass | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Duplicate search, upstream/r43 comparison, and `xenidx.py` variant queries | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Internal lane artifacts (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |

No refusal fallback model was invoked during this session. No submitted code or public user-facing prose was written.
