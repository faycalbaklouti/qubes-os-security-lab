# Summary - XF44-0321 (Chunk X44-0321)

- **Chunk:** `X44-0321` | tree `r44` (Xen 4.22.0 + Qubes `main` patch queue) | setup class `BOOT`
- **File reviewed:** `xen/arch/x86/bzimage.c:1-149` (149 lines, 4 functions)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 4 |
| `unreachable` | 1 (`bzimage_check`, boot only) |
| `lead` | 3 (`output_length`, `bzimage_headroom`, `bzimage_parse`; all `code-note` boot-only defects, 0 guest-reachable security leads) |
| `clean` | 0 |
| `not-built` | 0 |
| Leads reported in `FINDINGS.md` | 4 (`X44-0321-01` through `X44-0321-04`, all `code-note`) |
| Class changes (`BOOT` -> `G`) | 0 |

## Leads

No guest-reachable security vulnerabilities were found under the Qubes OS threat model. All 4 functions are compiled into `bzimage.init.o`, invoked solely from `__start_xen()` on the bootloader-provided dom0 kernel module `bi->mods[0]`, and zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:853-869`) before any untrusted guest exists (`CONFIG_XEN_GUEST` / `CONFIG_PV_SHIM` disabled in Qubes `r44`).

Four clear boot-only memory-safety defects are recorded in `FINDINGS.md` as `code-note` leads. All four are present in `r44`, `r43`, and newest upstream `QubesOS/xen` (`dev-qubes` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`). Note that an upstream `xen-devel` patch series addressing `X44-0321-02` (`[PATCH v2] x86/bzimage: Check that the payload lies within the image`, Oct 2026) was spotted in the tracker's list index, not yet merged in `dev-qubes`.

| Lead ID | Location | Class | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0321-01` | `xen/arch/x86/bzimage.c:13` | `code-note` | `medium` | `low` | `output_length()` dereferences `*(uint32_t *)(image + image_len - 4)` without checking `image != NULL` or `image_len >= 4`, causing a 1-4 byte out-of-bounds read before the buffer (or `(void *)-4` dereference on a 0-byte module via `bootstrap_map_bm()` returning `NULL`). |
| `X44-0321-02` | `xen/arch/x86/bzimage.c:86` | `code-note` | `medium` | `low` | `bzimage_headroom()` (lines 86-87) and `bzimage_parse()` (lines 118-119) add `(hdr->setup_sects + 1) * 512 + hdr->payload_offset` in 32-bit unsigned arithmetic (capable of wrapping mod `2^32`) and adopt `hdr->payload_length` without bounds-checking against `image_length`, causing out-of-bounds reads across `elf_is_elfbinary()`, `output_length()`, `gzip_check()`, `perform_gunzip()`, `decompress()`, and `elf_init()`. |
| `X44-0321-03` | `xen/arch/x86/bzimage.c:110` | `code-note` | `low` | `low` | `bzimage_parse()` receives `image_start = image_base + headroom` with `image_len = orig_size + headroom` (inflated by `setup.c:1618`) and passes the inflated `*image_len` directly to `bzimage_check()` (line 110) and `elf_is_elfbinary()` (line 122), reading past short non-bzImage modules into uncopied tail memory and bypassing `sizeof(struct setup_header)` / XSA-55 `sizeof(Elf32_Ehdr)` guards. |
| `X44-0321-04` | `xen/arch/x86/bzimage.c:129` | `code-note` | `medium` | `low` | `bzimage_parse()` invokes `perform_gunzip()` (`WSIZE = 2 GiB`) and `decompress()` (unbounded `outbuf` when `flush == NULL`) with no output-size limit matching the relocated buffer sized from `output_length()`, allowing out-of-bounds writes past the relocated module for standalone non-gzip compressed ELFs or corrupted size trailers. |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0321 LEDGER.tsv`: passed (`OK X44-0321 rows=4`).
- All 4 `## LEAD` headers in `FINDINGS.md` verified against `wave_status.py` `LEAD_RE`.

## Model provenance (from session transcript)

- **Class check, source review, bug-class pass, duplicate/variant search, and deliverable writing (all assistant turns):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallbacks).
- Internal source-review lane only; no fix code, upstream prose, or public submission text was written.
