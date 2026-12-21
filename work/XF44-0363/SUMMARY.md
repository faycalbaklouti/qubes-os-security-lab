# Summary — XF44-0363 (chunk `X44-0363`)

- **Chunk:** `X44-0363` (`xen/common/zstd/decompress.c:1-1500`, tree `r44`, initial class `BOOT`)
- **Final class:** `BOOT` (0 class changes; see `CLASS.md`)
- **Functions reviewed:** 30
  - `clean`: 0
  - `lead`: 0
  - `unreachable`: 25 (all compiled into `xen/common/unzstd.init.o` / `.init.text`, discarded at boot end in `init_done()`, reached only via `dom0_construct()` / `pvh_load_kernel()` -> `bzimage_parse()` -> `decompress()` -> `unzstd()` for the trusted dom0 kernel module)
  - `not-built`: 5 (`ZSTD_copyDCtx`, `ZSTD_isFrame`, `ZSTD_getFrameContentSize`, `ZSTD_findDecompressedSize`, `ZSTD_decompressBlock`, all excluded under `#ifdef BUILD_DEAD_CODE`)
- **Leads:** 0 (`FINDINGS.md` records `No leads`)
- **Class changes:** 0 (`CLASS.md` documents the verified boot-only call chain and confirms `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c` is gated on `CONFIG_LIBXC_MINIOS=y` and not built in dom0 `libxenguest.so`)
- **Ledger gate:** `ledger_check.py X44-0363 LEDGER.tsv` -> `OK X44-0363 rows=30` (exit 0)
- **Non-memory-safety note:** `ZSTD_getFrameParams:289` truncates 64-bit `frameContentSize` to `U32` for `windowSize` on `singleSegment=1, fcsID=3` frames >= 4 GiB; downstream code enforces all buffer bounds against `dstCapacity`, `outBuffSize`, `base`, and `vBase`, so no memory-safety defect results.
- **Upstream / cross-tree check:** `r44` matches `r43` and newest upstream `/srv/qubes-lab/repos/xen` identically (`diff` empty); `xsa-history.tsv` lists no XSAs for `xen/common/zstd/decompress.c`.

## Model Record (from session transcript)

- **Class check, source review, table verification, ledger, and deliverable reports:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant messages in transcript, no refusal fallbacks).
- **Submitted code or public prose:** none (source review only; no patches, PRs, issues, or mails queued).
