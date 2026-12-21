# Summary for XF44-0353 (Chunk X44-0353)

## Counts
- **Chunk**: `X44-0353` (`r44`, class `BOOT`, `xen/common/libelf/libelf-dominfo.c:1-673;xen/common/libelf/libelf-loader.c:1-585`)
- **Total functions**: 20 (7 in `libelf-dominfo.c`, 13 in `libelf-loader.c`)
- **LEDGER.tsv verdicts**:
  - `clean`: 0
  - `lead`: 2 functions (`elf_init`, `elf_load_bsdsyms`) covering 3 `code-note` leads (0 security leads)
  - `unreachable`: 15
  - `not-built`: 3 (`elf_call_log_callback`, `elf_set_log`, `elf_load_image` lines 134-141, all `#ifndef __XEN__`)
- **Class changes**: 0 (all 20 functions confirmed `BOOT`)
- **Ledger gate**: `python3 /srv/lanes/xenwave/ledger_check.py X44-0353 LEDGER.tsv` -> `OK X44-0353 rows=20`

## Leads
All 3 leads are `code-note` memory-safety findings (not security issues under the Qubes OS threat model; 0 guest-reachable security leads):
1. `LEAD X44-0353-01` (`xen/common/libelf/libelf-loader.c:323`, `elf_load_bsdsyms` + `elf_parse_bsdsyms:204-210`) — `[code-note]` 32-bit `elf_load_bsdsyms` computes `symtab_base` with `sizeof(struct elf_sym_header)` (260 B) while `elf_parse_bsdsyms` reserves 192 B, writing up to 68 B past `bsd_symtab_pend` / `dest_size` (`defect: high`, `trigger under Qubes defaults: low`).
2. `LEAD X44-0353-02` (`xen/common/libelf/libelf-loader.c:44`, `elf_init`) — `[code-note]` `elf_init` calls `elf_err(elf, ...)` before zeroing `*elf` at line 48, invoking an uninitialized function pointer `elf->log_callback` in `!__XEN__` builds (`tools/xcutils/readnotes.c:181,260` on any non-ELF file) (`defect: high`, `trigger under Qubes defaults: low`).
3. `LEAD X44-0353-03` (`xen/common/libelf/libelf-loader.c:386`, `elf_load_bsdsyms`) — `[code-note]` five error return paths (lines 386, 409, 420, 437, 455) skip `elf_set_xdest(elf, NULL, 0)`, leaving a dangling stack pointer `&header` in `elf->xdest_base` (`defect: medium`, `trigger under Qubes defaults: low`).

Additional non-memory-safety notes recorded in `LEDGER.tsv` (not filed as leads): `elf_xen_parse` (line 654) ignores `-1` returned by `elf_xen_parse_guest_info`; `elf_load_binary` does not reject `filesz > memsz` (bypassing `remain_allow_copy` in `!__XEN__` and underflowing `memsz - filesz` in `__XEN__`'s explicitly dom0-trusted `elf_load_image`); `elf_init` phdr/shdr offset additions (lines 56-68) can wrap 64-bit unsigned arithmetic (reads remain guarded by `elf_access_ok`).

## Model Record (from session transcript)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) — 100% of assistant turns (caller/reachability analysis, full source review, ledger, findings, class check, summary). No fallback model was invoked.
