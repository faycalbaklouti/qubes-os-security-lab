# Independent Cross-Family Prose Review (Round 2 Final Sign-Off): W7-1-02 (`QubesOS/qubes-desktop-linux-xfce4-xfwm4` `[sec:mid]`)

- Reviewer model: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family against Claude Sonnet 5.5 prose author)
- Date: 2026-12-28
- Prior review: `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/review-prose-neon.md` (`CHANGES_NEEDED`)
- Reviewed files (read-only):
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/issue-title.txt`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/issue-body.md`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/pr-title.txt`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/pr-body.md`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/README.md`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/style-check.log`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/render-md.log`
- **VERDICT: APPROVE**

## Round-1 Blocker Verification

### 1. Exact Claude Sonnet transcript provenance (Round 1 + Round 2) — RESOLVED

Direct turn-by-turn audit of both prose lane transcripts and their underlying session files confirms that **only Claude Sonnet 5.5 wrote or edited any prose across Round 1 and Round 2**, while **Claude Sonnet 5.6 and 5.5 wrote the patch**:

- Round 1 (`/srv/lanes/PROSE-W7-1-02-XFWM4-UAF-20261228/out.jsonl` and session `2026-12-28T12-12-18-135Z_01a2bc90-d557-72b0-918e-eb6a21f218e9.jsonl`):
  - `ai-gateway-anthropic/claude-sonnet-5-6`: 0 successful turns, 1 error (`HTTP 503`).
  - `anthropic/claude-sonnet-5-6`: 0 successful turns, 1 error (`HTTP 503`).
  - `ai-gateway-anthropic/claude-sonnet-5-5`: 85 successful turns, 0 errors (authored all Round-1 prose files).
- Round 2 (`/srv/lanes/PROSE-W7-1-02-XFWM4-UAF-R2-20261228/out.jsonl` and session `2026-12-28T12-53-59-239Z_01a2bcb6-ff47-7fdc-8892-7bfba435b4eb.jsonl`):
  - `ai-gateway-anthropic/claude-sonnet-5-6`: 1 successful turn (turn 1 only ran `todo init` and listed the prose directory / read `review-prose-neon.md`; 0 prose files read, 0 edits/writes), then 1 error (`HTTP 503` on turn 2).
  - `anthropic/claude-sonnet-5-6`: 0 successful turns, 1 error (`HTTP 503` on turn 3).
  - `ai-gateway-anthropic/claude-sonnet-5-5`: 45 successful turns, 0 errors (all verification, all three `edit` calls on turns 33-35, fresh check logs, and `STATUS`).
- Upstream lanes re-verified:
  - Discovery (`HUNT-W7-1-GUI-WM-20261228`): `ai-gateway/gemini/gemini-4-carbon` only.
  - Triage (`TRIAGE-W7-1-NEON-20261228`): `ai-gateway/gemini/gemini-4-neon` with automatic fallback to `ai-gateway/gemini/gemini-4-carbon` after a `content_filter` error.
  - Patch (`FIX-W7-1-02-XFWM4-UAF-20261228`): `ai-gateway-anthropic/claude-sonnet-5-6` (11 successful turns, including editing `terminate.c`, `client.h`, `client.c` on turn 9) and `ai-gateway-anthropic/claude-sonnet-5-5` (78 successful turns).
  - Code review: `GPT 6.3 Astra` (2 rounds) and `Gemini 4 Neon` (final tree, `REV-W7-1-02-NEON-20261228`).
  - Prose review: `Gemini 4 Neon` (`REV-PROSE-W7-1-02-NEON-20261228` and `REV-PROSE-W7-1-02-R2-NEON-20261228`).

All four disclosure locations now match the transcripts accurately and agree with one another:

- `issue-body.md` line 120: `Written with AI assistance: Gemini 4 Carbon found the bug, Gemini 4 Neon and Carbon triaged it, Claude Sonnet 5.5 wrote the text and Gemini 4 Neon reviewed it, with no check by hand.`
- `pr-body.md` line 117: `Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch, Claude Sonnet 5.5 wrote the text, Gemini 4 Neon reviewed both, GPT 6.3 Astra reviewed the patch, with no check by hand.`
- `README.md` lines 228-229 (`Models used` table): `| Text of the issue, the pull request and this page | Claude Sonnet 5.5 |` and `| Review of the text | Gemini 4 Neon |`.
- `README.md` line 234: `Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch, Claude Sonnet 5.5 wrote the text, Gemini 4 Neon reviewed both, GPT 6.3 Astra reviewed the patch, with no check by hand.`

### 2. Verbatim `at 2.50s` in quoted live dom0 trace + explanatory note — RESOLVED

Both `pr-body.md` (line 102) and `README.md` (line 148) preserve the live trace line verbatim from `live-qubes-4.3.2.log` line 15 with only the internal test window title (`W712-HUNG-TEST`) replaced by `...`:

```text
HELPER_DIALOG_SPAWNED at 2.50s: 161535 /usr/lib64/xfce4/xfwm4/helper-dialog 0x4400001 [dom0] ...
```

All other 9 lines in the quoted live trace match `live-qubes-4.3.2.log` byte-for-byte. Directly below the code block, both `pr-body.md` (line 111) and `README.md` (line 157) add:

> The `...` replaces the test window's title. The `2.50s` is the live script's own figure, not the delay from the close request: xfwm4 waits 3000 ms before it starts the dialog, and the Xvfb runs measured 3058 to 3231 ms.

This avoids claiming an unverified polling-loop implementation detail (since the live harness script is not stored in the proof folder or transcripts), cleanly explains the `2.50s` vs 3000 ms `CLIENT_PING_TIMEOUT` discrepancy, and aligns with the narrowed phrasing `"every kept Xvfb run"` in `pr-body.md` (line 21) and `README.md` (line 54).

### 3. `README.md` rerun command uses `./0010-...` — RESOLVED

`README.md` line 205 now uses:

```sh
FIX=./0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch
```

Line 199 explicitly instructs running the commands from `/work` (the proof directory). Verified against `tests/build-asan.sh` lines 21-25 (`*/*) file="$p" ;;`), which resolves any patch argument containing `/` as given instead of looking it up inside `<directory with the Qubes patches>`.

### 4. Round-1 Non-Blocking Polish Items Also Applied

- `issue-body.md` Steps 1-3 (lines 11-13) now link `tests/build-asan.sh`, `tests/xfwm4_dialog_test.c`, and `tests/run-tests.sh` directly using `PROOF_COMMIT_SHA` permalinks matching the proof folder URL on line 118.
- `issue-body.md` `### Brief summary` (line 7) and `pr-body.md` opening paragraph (line 1) were tightened from 66 words to 60 words (3 sentences) while keeping all four security grounds and the tested/untested boundary intact.

## Independent Mechanical Checks & Regression Scan

### `/root/.omo/agent/skills/qubes-description-quality/tools/style-check`
- `issue-body.md` (`--kind issue --repo QubesOS/qubes-issues --title "<issue-title.txt>"`): `result: 0 failures, 0 warnings` (exit 0; 608 visible words)
- `pr-body.md` (`--kind pr-body --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4 --title "<pr-title.txt>"`): `result: 0 failures, 0 warnings` (exit 0; 288 visible words)
- `README.md` (`--kind issue --repo QubesOS/qubes-desktop-linux-xfce4-xfwm4`): `result: 0 failures, 0 warnings` (exit 0; 1462 visible words)

### `python3 /srv/lanes/tools/render_md.py --check`
- `issue-body.md`: `0 errors, 0 warnings` (exit 0)
- `pr-body.md`: `0 errors, 0 warnings` (exit 0)
- `README.md`: `0 errors, 0 warnings` (exit 0)

Saved logs (`style-check.log` and `render-md.log`, dated `2026-12-28 13:17 UTC`) match the fresh independent runs.

### Verbatim Traces & Prohibition Scan
- All ASan, `destroy` test summary, matrix, strace, and live trace blocks across all three Markdown files match their source logs verbatim (only `W712-HUNG-TEST` -> `...` in the live trace).
- Prohibition scan across all 5 files (`issue-title.txt`, `issue-body.md`, `pr-title.txt`, `pr-body.md`, `README.md`): 0 internal IDs, 0 hostnames, 0 KSM mentions, 0 semicolons outside code fences, 0 em/en dashes, 0 non-ASCII characters, 0 bold-headed bullets, 0 `"shape review"` hits, and model names appear only in the disclosure lines and `Models used` table.

## Publisher Checklist Before Pushing/Posting (Non-Blocking)

1. Scrub internal tokens/paths when copying companion files into the public proof folder: `live-qubes-4.3.2.log` (`W712-HUNG-TEST`, `W712-REG-TERM`, `xfwm4-w712-patched`, `LIVE_W7_1_02_COMPLETE`) and `review-gemini-neon.md` (`W7-1-02`, `w7-1-02`, `/tmp/deep-races-20261227/...`).
2. Substitute all placeholders at publish time: `PROOF_COMMIT_SHA` (4 occurrences in `issue-body.md`, 1 in `pr-body.md`), `ISSUE_NUM` (1 in `pr-body.md`, 2 on line 7 of `README.md`), and `PR_NUM` (2 on line 7 of `README.md`).
3. Leave `review-prose-neon.md` and `review-prose-r2-neon.md` out of the public proof folder unless scrubbed and added to `README.md`'s `Files in this proof folder` block.
