# landing-zone PCR18 harness behind TrenchBoot/landing-zone#78

lz_header.bin built with the upstream Makefile and a harness that checks what extend_pcr hashes; not booted on DRTM hardware.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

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
