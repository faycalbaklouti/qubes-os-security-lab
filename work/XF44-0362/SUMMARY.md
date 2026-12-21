# Summary: Lane XF44-0362 (Chunk X44-0362)

- Chunk: `X44-0362` | tree `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue) | class `BOOT` | 380 lines | 18 functions | `xen/common/zstd/bitstream.h:1-380`
- Class check result: 0 class changes. All 18 functions remain in class `BOOT`; no untrusted guest, stub domain, or driver domain can reach them under Qubes OS defaults.
- Function counts (`LEDGER.tsv`):
  - Total functions: 18
  - `clean`: 0
  - `lead`: 0
  - `unreachable`: 9 (`BIT_highbit32`, `BIT_initDStream`, `BIT_lookBits`, `BIT_lookBitsFast`, `BIT_skipBits`, `BIT_readBits`, `BIT_readBitsFast`, `BIT_reloadDStream`, `BIT_endOfDStream`)
  - `not-built`: 9 (`BIT_initCStream`, `BIT_addBits`, `BIT_addBitsFast`, `BIT_flushBitsFast`, `BIT_flushBits`, `BIT_closeCStream`, `BIT_getUpperBits`, `BIT_getMiddleBits`, `BIT_getLowerBits`)
- Leads (`FINDINGS.md`): 0 leads (0 security leads, 0 `code-note` leads).
- Tree and history comparison: `r43` and upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`) are byte-for-byte identical to `r44`; `xsa-history.tsv` has no entries for `xen/common/zstd/bitstream.h`.
- Gate verification: `python3 /srv/lanes/xenwave/ledger_check.py X44-0362 LEDGER.tsv` passed (`OK X44-0362 rows=18`), verified on both local and `aws` copies.
- Model record (from session transcript):
  - Class check, source review, caller-invariant verification, upstream/history comparison, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallbacks). No submitted code, patches, or public prose were written.
- Hosts (`boot_id`):
  - `aws2`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
  - `aws`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`
