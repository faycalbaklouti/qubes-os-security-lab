# XEN-WAVE-SETUP-20261219-rev3: summary

Third independent offline review of the Xen per-file wave setup, limited to round 2's blocking calibration-blindness finding, answers-file isolation, the four non-blocking items, and full prompt generation from the current `chunks.tsv`.

**Verdict:** `VERDICT: accept` (see `REVIEW.md`).

- **Check 1 (calibration blindness):** `samples/XFC-0001.prompt.md`, `XFC-0002.prompt.md`, and `XFC-0003.prompt.md` were read in full and scanned against all forbidden paths and tools. No instruction sends the finder to `r43`, to this file's copy in `trees/r44` or `trees/r43`, to `/srv/qubes-lab/repos/xen`, to `xsa-history.tsv`, to `xenidx.py similar` on this file, to other lanes' directories or transcripts, or to `/root`. The prohibition holds for the whole session, including after writing a lead, and no step of `METHOD` contradicts `CALIBRATION CHUNK`.
- **Check 2 (answers file):** Confirmed no copy of `xenwave-calib-answers.md` (or `XFC-SCORE-20261220.prompt.md`) exists under `/root`, `/srv`, or `/tmp` on `aws2`, and no file in `/srv/lanes/xenwave/` or its subfolders holds any of its content (only `SUMMARY.md:40` mentions the old path `aws2:/root/xenwave-calib-answers.md`, which is gone).
- **Check 3 (non-blocking items #1-#4):**
  - #1 fixed: `XEN-FINDER-D0.template.md:10` points to items `a` to `l` of `METHOD` step 4 in `/srv/lanes/xenwave/orchestrator/XEN-FINDER.template.md`, which exists and has all 12 items.
  - #2 fixed: `/srv/lanes/xenwave-status/chunks.tsv` has 497 rows (exact 11 `DATA_ONLY` rows removed), `chunks` symlinks to `/srv/lanes/xenwave/chunks`, live `wave_status.py --remote aws --base /srv/lanes/xenwave-status` exited `0` cleanly, and `wave_status.py` counts 497 chunks (verified both via `chunk_ids()` and simulated 25/497 and 497/497 runs).
  - #3 noted: `index/sanity.txt:101-108` remains unchanged as permitted.
  - #4 fixed: `XEN-VERIFIER.template.md:4` lists `CLASS.md`, `CASES.tsv`, `TABLE.tsv`, and `MACROS.tsv`, and `xenwave_prompts.py` exits `rc=1` with usage text on stderr for all 12 tested bad-argument invocations (and exits `rc=1` on unknown `--ids`).
- **Check 4 (full generation):** Generated all prompts from `/srv/lanes/xenwave/chunks.tsv` (508 rows) into a scratch directory: 11 `DATA_ONLY` chunks skipped, 497 unique prompts generated (`rc=0`, empty stderr) with exact class templates (352 `G` incl. 3 `calib`, 68 `D0`, 77 `BOOT`), 3 `SPECIAL CHUNK:` prompts, 0 unfilled placeholders, and 11/11 byte-identical matches with `samples/*.prompt.md` (plus clean `XV-PILOT`, `XV-CAL`, and `XL-001` generation). Removed the scratch directory afterward.

## Hosts

- aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`)
- aws (`<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`)

## Models used

| Step | Model |
|---|---|
| All review checks (calibration blindness audit, answers-file scans, non-blocking item checks, live `wave_status.py --remote` run, full 497-prompt scratch generation), `REVIEW.md`, `SUMMARY.md`, `STATUS` | ai-gateway/gemini/gemini-4-neon (reasoning: xhigh) |

From this session's transcript before writing `SUMMARY.md` (`PI_SESSION_FILE`: 13 assistant messages; `/srv/lanes/XEN-WAVE-SETUP-20261219-rev3/out.jsonl`: 38 assistant records): 100% of assistant responses came from `ai-gateway/gemini/gemini-4-neon` with no refusal fallback, an independent model family from the Claude model that updated the prompt generator and templates.

Nothing was posted, pushed, or mailed, no subagents were started, no setup, status, or orchestrator files were left modified (an accidental `/srv/lanes/xenwave/__pycache__` created during an initial `import wave_status` was removed immediately and confirmed absent), and all temporary scratch files and directories were removed.
