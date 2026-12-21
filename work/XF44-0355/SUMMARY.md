# Summary — Lane XF44-0355 (Chunk X44-0355)

- **Chunk:** `X44-0355` | tree `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue) | class `BOOT` | 340 lines | 4 functions | `xen/common/lz4/decompress.c:1-340`
- **Class check result:** 0 class changes. All 4 functions remain `BOOT`; no untrusted qube, stub domain, or driver domain can reach them under Qubes OS defaults.
- **Function counts (`LEDGER.tsv`):**
  - Total functions: 4
  - `clean`: 0
  - `lead`: 2 (`lz4_uncompress`, `lz4_decompress` — both boot-only `code-note`, not security)
  - `unreachable`: 0
  - `not-built`: 2 (`lz4_uncompress_unknownoutputsize`, `lz4_decompress_unknownoutputsize`)
- **Leads (`FINDINGS.md`):** 2 leads, both `code-note` (not security under the Qubes OS threat model; already documented in tracker advisories 37 and 45 with local verified patches `p1-xen-419/0011` and `s1-xen-boot/0010`, still unfixed in upstream Xen `dev-qubes` `119f9b8f47`):
  - `X44-0355-01` (`xen/common/lz4/decompress.c:63`): `code-note` — unbounded input reads in `lz4_uncompress()` because `lz4_decompress()` discards `*src_len` (`defect: high`, `trigger under Qubes defaults: low`).
  - `X44-0355-02` (`xen/common/lz4/decompress.c:99`): `code-note` — `lz4_uncompress()` accepts zero match offset (`ref == cpy`) and reads uninitialized destination memory (`defect: medium`, `trigger under Qubes defaults: low`).
- **Verification:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0355 LEDGER.tsv` passed (`OK X44-0355 rows=4`).
- **Model record (from session transcript):**
  - Class check, source audit, duplicate/variant checks, and internal lane files (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallbacks). No submitted code, patches, or public prose were written.
- **Hosts (`boot_id`):**
  - `aws2`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
  - `aws`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`
