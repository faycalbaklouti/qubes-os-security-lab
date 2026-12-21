# Summary — XF44-0320 (Chunk X44-0320)

- **Chunk:** `X44-0320` (`tree r44`, `class BOOT`, 1,410 lines across `xen/arch/x86/boot/video.S:1-1006`, `xen/arch/x86/boot/wakeup.S:1-175`, `xen/arch/x86/boot/x86_64.S:1-229`)
- **Upstream check:** All three files in `r44` match newest upstream Xen (`119f9b8f47`) identically; `xsa-history.tsv` lists 0 historical XSAs for these files.

## Counts

- **Total functions:** 98 (90 in `xen/arch/x86/boot/video.S`, 8 in `xen/arch/x86/boot/wakeup.S`, 0 chunk-listed in `xen/arch/x86/boot/x86_64.S` whose lines 1-229 were also reviewed in full)
- **clean:** 0
- **lead:** 0
- **unreachable:** 98
- **not-built:** 0
- **Class changes:** 0 (all 98 functions verified `BOOT`)

## Gate check

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0320 LEDGER.tsv` -> `OK X44-0320 rows=98` (exit 0)

## Model record (from session transcript)

- **Class check, source review, ledger, findings, class report, and summary:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); 100% of assistant turns ran on this model with no refusal fallbacks.
