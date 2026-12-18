# landing-zone: the PCR 18 harness behind TrenchBoot/landing-zone#78

The fix makes the landing zone measure the complete Multiboot2 information (MBI) into PCR 18, instead of other memory. A harness checks what `extend_pcr` hashes: before the fix, bytes at `0x7801b4900020` instead of the 40-byte MBI. `lz_header.bin` was built with the upstream Makefile. Nothing was booted on DRTM hardware. The issue is [TrenchBoot/landing-zone#78](https://github.com/TrenchBoot/landing-zone/issues/78), and on 18 December 2026 it was open.

## What the logs show

| File | What it shows |
|---|---|
| [`landing-zone-mbi-pre.log`](landing-zone-mbi-pre.log) | `FAIL: PCR18 hashes 0x7801b4900020 instead of MBI 0x40e19000 (40 bytes)` |
| [`landing-zone-mbi-post.log`](landing-zone-mbi-post.log) | `PASS: PCR18 hashes the complete 40-byte MBI at 0x401b5000` |
| [`landing-zone-v2-build.log`](landing-zone-v2-build.log) | the `v2` build of `lz_header.bin` with the upstream flags, among them `-Wall -Werror`. The linker warns about an executable stack and a segment with RWX permissions. |

Only lab host names, addresses and instance IDs were changed in the logs.

| File | Bytes |
|---|---|
| [`landing-zone-mbi-pre.log`](landing-zone-mbi-pre.log) | 71 |
| [`landing-zone-mbi-post.log`](landing-zone-mbi-post.log) | 58 |
| [`landing-zone-v2-build.log`](landing-zone-v2-build.log) | 3827 |

<!-- models: TrenchBoot/landing-zone#78 -->
## Models used for each step of TrenchBoot/landing-zone#78

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (no record names the session that found it) |
| verification | Claude Opus 5.5 (harness runs, 12 Dec) |
| review | GPT 6.3 Astra (critique of the plan, then cut and reader checks of this text and title, 16 Dec); no review before the first posting is recorded |
| text | Claude Fable 5.1 wrote this text (16 Dec) and GPT 6.3 Astra's cuts were taken unchanged; Claude Opus 5.5 wrote the fact sheet and plan and answered the critiques; earlier versions by Claude Opus 5.5 and Gemini 4 Neon |
| kind judgement | unknown (the tag was kept as filed; no kind check names this issue) |
<!-- /models: TrenchBoot/landing-zone#78 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
