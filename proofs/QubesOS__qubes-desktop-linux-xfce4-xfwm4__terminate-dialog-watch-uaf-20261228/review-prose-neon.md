# Independent Cross-Family Prose Review: W7-1-02 (`QubesOS/qubes-desktop-linux-xfce4-xfwm4` `[sec:mid]`)

- Reviewer model: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family against Claude Sonnet 5.5 prose author)
- Date: 2026-12-28
- Reviewed files (read-only):
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/issue-title.txt`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/issue-body.md`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/pr-title.txt`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/pr-body.md`
  - `/tmp/deep-races-20261227/fix-w7-1-02-xfwm4-uaf/prose/README.md`
- **VERDICT: CHANGES_NEEDED**

## Blocking Issues (Must Fix Before Posting)

### 1. Inaccurate Claude Sonnet transcript provenance in all three Markdown files

Direct turn-by-turn audit of `/srv/lanes/PROSE-W7-1-02-XFWM4-UAF-20261228/out.jsonl` (and session transcript `/root/.omo/agent/sessions/--srv-lanes-PROSE-W7-1-02-XFWM4-UAF-20261228--/2026-12-28T12-12-18-135Z_01a2bc90-d557-72b0-918e-eb6a21f218e9.jsonl`) shows:

- `ai-gateway-anthropic/claude-sonnet-5-6`: **0 successful turns**, 1 error turn (`HTTP 503`, `text_len=0`, `tools=[]`).
- `anthropic/claude-sonnet-5-6`: **0 successful turns**, 1 error turn (`HTTP 503`, `text_len=0`, `tools=[]`).
- `ai-gateway-anthropic/claude-sonnet-5-5`: **85 successful turns**, 0 errors.

By contrast, `/srv/lanes/FIX-W7-1-02-XFWM4-UAF-20261228/out.jsonl` has **11 successful turns** on `ai-gateway-anthropic/claude-sonnet-5-6` and **78 successful turns** on `ai-gateway-anthropic/claude-sonnet-5-5`, and `/srv/lanes/TRIAGE-W7-1-NEON-20261228/out.jsonl` has **27 successful turns** on `ai-gateway/gemini/gemini-4-neon` and **11 successful turns** on `ai-gateway/gemini/gemini-4-carbon` (`HUNT-W7-1-GUI-WM-20261228/out.jsonl`: 54 turns on `ai-gateway/gemini/gemini-4-carbon`; `REV-W7-1-02-NEON-20261228/out.jsonl`: 17 turns on `ai-gateway/gemini/gemini-4-neon`; child `st_01a2bc6e`: 2 rounds on `openai/gpt-6.3-astra`).

Therefore, **Claude Sonnet 5.6 and 5.5 wrote the patch, tests, and scripts, whereas only Claude Sonnet 5.5 wrote the prose.** All three Markdown files currently over-credit Claude Sonnet 5.6 for writing the text, and `README.md`'s closing line also omits that Gemini 4 Neon reviewed the text:

1. **`issue-body.md` line 120:**
   - Current: `Written with AI assistance: Gemini 4 Carbon found the bug and Gemini 4 Neon triaged it, Claude Sonnet 5.6 and 5.5 wrote the text and Gemini 4 Neon reviewed it, with no check by hand.`
   - Fix: remove `5.6 and` for the text writer, and include the Gemini 4 Carbon triage fallback (or keep it aligned with `triage-w7-1-neon.json` and `README.md`):
     `Written with AI assistance: Gemini 4 Carbon found the bug, Gemini 4 Neon and Carbon triaged it, Claude Sonnet 5.5 wrote the text and Gemini 4 Neon reviewed it, with no check by hand.` (33 words)
2. **`pr-body.md` line 115:**
   - Current: `Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch and text, Gemini 4 Neon reviewed both, GPT 6.3 Astra reviewed the patch, and no step was checked by hand.`
   - Fix: distinguish the patch writers (`Claude Sonnet 5.6 and 5.5`) from the text writer (`Claude Sonnet 5.5`):
     `Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch, Claude Sonnet 5.5 wrote the text, Gemini 4 Neon reviewed both, GPT 6.3 Astra reviewed the patch, with no check by hand.` (34 words)
3. **`README.md` line 226 (`Models used` table):**
   - Current: `| Text of the issue, the pull request and this page | Claude Sonnet 5.6 and 5.5 |`
   - Fix: `| Text of the issue, the pull request and this page | Claude Sonnet 5.5 |`
4. **`README.md` line 232 (closing disclosure):**
   - Current: `Written with AI assistance: Gemini 4 Carbon found the bug, Claude Sonnet 5.6 and 5.5 wrote the patch and text, Gemini 4 Neon and GPT 6.3 Astra reviewed the patch, with no check by hand.`
   - Fix: fix `5.6 and 5.5` for text AND include Gemini 4 Neon's text review so it agrees with the `Models used` table 6 lines above:
     `Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch, Claude Sonnet 5.5 wrote the text, Gemini 4 Neon reviewed both, GPT 6.3 Astra reviewed the patch, with no check by hand.` (34 words; Gemini 4 Carbon discovery and Neon/Carbon triage remain documented in the `Models used` table directly above).

### 2. Non-verbatim elision of `at 2.50s` in the live dom0 trace (`pr-body.md` line 103, `README.md` line 149)

- Raw `live-qubes-4.3.2.log` line 15:
  `HELPER_DIALOG_SPAWNED at 2.50s: 161535 /usr/lib64/xfce4/xfwm4/helper-dialog 0x4400001 [dom0] W712-HUNG-TEST`
- Drafted line in `pr-body.md` and `README.md`:
  `HELPER_DIALOG_SPAWNED ...: 161535 /usr/lib64/xfce4/xfwm4/helper-dialog 0x4400001 [dom0] ...`
- Scrubbing the internal audit token `W712-HUNG-TEST` is required so no internal ID leaks. However, silently replacing `at 2.50s` with `...` inside a quoted trace hides a numeric anomaly that any reviewer opening `live-qubes-4.3.2.log` will immediately see. Keep `at 2.50s` verbatim (scrubbing only the test window title `W712-HUNG-TEST`) and add one plain sentence below the code block noting that the `2.50s` value comes from the live harness's own polling loop rather than measuring from `_NET_CLOSE_WINDOW` (whereas the Xvfb test program measured 3058 to 3231 ms against xfwm4's 3000 ms `CLIENT_PING_TIMEOUT`).

### 3. Broken rerun command in `README.md` (`How to rerun`, line 203)

- `README.md` lines 202-205 write:
  ```sh
  FIX=0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch
  tests/build-asan.sh base xfwm4-4.18.0.tar.bz2 <directory with the Qubes patches> $BASE
  tests/build-asan.sh patched xfwm4-4.18.0.tar.bz2 <directory with the Qubes patches> $BASE $FIX
  ```
- `tests/build-asan.sh` lines 21-25 resolve patch arguments as:
  ```bash
  case "$p" in
      */*) file="$p" ;;
      *) file="$PATCHDIR/$p" ;;
  esac
  ```
- Without a `/` in `$FIX`, `build-asan.sh` looks for `<directory with the Qubes patches>/0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch`, which fails if `<directory with the Qubes patches>` is an unpatched upstream `qubes-desktop-linux-xfce4-xfwm4` checkout (`0001..0009` only). Change line 203 to:
  ```sh
  FIX=./0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch
  ```

## Non-Blocking Notes (Recommended Polish & Publisher Checklist)

1. **Direct links to helper scripts in `issue-body.md` Steps 1-3 (lines 11-18):** `tests/build-asan.sh`, `tests/xfwm4_dialog_test.c`, and `tests/run-tests.sh` are referenced by relative path with `"from the proof folder linked below"`, while the proof folder URL sits at line 118. Linking the proof folder or those three scripts directly in Steps 1-3 (using the `PROOF_COMMIT_SHA` placeholder) makes them immediately clickable and follows the standing rule against referencing helper scripts without direct links.
2. **Brief summary length in `issue-body.md` (line 7):** Currently 66 words (3 sentences), just over the ~30-60 word guidance. Optional 6-10 word trim while applying the blocking edits would put it squarely inside the target range without losing any of the four security grounds.
3. **Internal ID scrubbing before publishing companion files listed in `README.md`:** `README.md`'s `Files in this proof folder` lists `live-qubes-4.3.2.log` and `review-gemini-neon.md`. Currently `live-qubes-4.3.2.log` contains internal tokens (`W712-HUNG-TEST`, `W712-REG-TERM`, `xfwm4-w712-patched`, `LIVE_W7_1_02_COMPLETE`) and `review-gemini-neon.md` contains `W7-1-02`, `w7-1-02`, and `/tmp/deep-races-20261227/...`. The publisher must scrub those internal tokens/paths when copying both files into the public proof folder (and update `Files in this proof folder` if `review-prose-neon.md` is included there as well).

## Verified Accurate Checks (No Changes Needed)

### 1. Commit SHAs, Tree Hash, Binary Hashes, and Upstream Xfce Metadata
- Package base (`origin/main`): `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f` — verified via `git rev-parse origin/main`.
- Reviewed commit (`HEAD`): `32d0ce06200cfe6044f962913f93312001370b4b` — verified via `git rev-parse HEAD` (1 commit, unsigned, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by`/`Signed-off-by`).
- Reviewed tree (`HEAD^{tree}`): `8b43972d6e5e87b2c7e52519234405cfcf499d56` — verified via `git rev-parse HEAD^{tree}`.
- Shipped binary SHA256 (patched): `e6db67f866639a27909e789567d44496fc1f6483924172f312ce41f47203fdb6` — verified against `xfwm4-patched-fc41` and `live-qubes-4.3.2.log`.
- Unpatched container binary SHA256: `1e00d3e22b632cbd0135c01d0ba6c8eef192431ea129cc7d17e865808dea7d97` — verified against `xfwm4-base-fc41`.
- Stock dom0 `/usr/bin/xfwm4` SHA256: `1b6a0c94feaeb5984281c92924ffc77c873dde2e347f7e814a62ba38abc38161` — verified against `live-qubes-4.3.2.log`.
- Quilt patch SHA256: `0052878f38804badfe6894759b9e7870e70cd5beabe2efc65b893e6929e8aa9c` — verified against `repo/0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch`.
- Upstream Xfce commit `9f2315e6df348a2c7a66f9231fb964cfaf2b9359`: verified via GitHub API (author `correctmost`, date `2025-06-26T12:26:14Z`, +14/-4 lines; ancestor of `xfwm4-4.21.0` and `xfce-4.22pre1`; absent from `xfwm4-4.18.0`, `xfwm4-4.19.0`, `xfwm4-4.19.1`, `xfwm4-4.20.0`).
- `QubesOS/qubes-desktop-linux-xfce4-xfwm4` `xfce-4.20` branch builds `4.20.0` — verified via raw `version` file on `xfce-4.20`.
- `QubesOS/qubes-desktop-linux-xfce4-xfwm4#26` is open and claims `0010` / `Patch9:` — verified via GitHub API.

### 2. External Permalinks (HTTP 200) and Inline Code Snippets
All 6 non-placeholder external URLs returned HTTP 200:
- `https://github.com/xfce-mirror/xfwm4/blob/3967f5f5c73944f59cdf4ab7ad95123999b7cd7f/src/terminate.c#L145-L150` (HTTP 200; commit matches tag `xfwm4-4.18.0`; 6 lines match inline snippet verbatim)
- `https://github.com/xfce-mirror/xfwm4/blob/3967f5f5c73944f59cdf4ab7ad95123999b7cd7f/src/client.c#L1422-L1431` (HTTP 200; 10 lines match inline snippet verbatim)
- `https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/gui-common/txrx-vchan.c#L94-L101` (HTTP 200; 8 lines match inline snippet verbatim)
- `https://github.com/xfce-mirror/xfwm4/commit/9f2315e6df348a2c7a66f9231fb964cfaf2b9359` (HTTP 200)
- `https://gitlab.xfce.org/xfce/xfwm4/-/work_items/822` (HTTP 200)
- `https://gitlab.xfce.org/xfce/xfwm4/-/merge_requests/170` (HTTP 200)

Placeholder URLs (`PROOF_COMMIT_SHA`, `PR_NUM`, `ISSUE_NUM`) are cleanly formatted for publish-time substitution.

### 3. Verbatim ASan, Test, Matrix, Strace Traces & Evidence Separation
- ASan stack trace (12 lines): 100% verbatim match with `out/base-asan-destroy-xfwm4.log`.
- `destroy` test summary (5 lines): 100% verbatim match with `out/base-asan-destroy-test.log`.
- Matrix summary (21 lines): 100% verbatim match across `out/matrix-{base-asan,patched-asan,base-rpm,patched-rpm}.txt`.
- strace summaries (6 lines): 100% verbatim match with `out/{base,patched}-rpm-strace-destroy-strace-summary.txt`.
- Dialog-open timing range `3058 to 3231 ms`: verified across all 32 dialog-open measurements in `out/*-test.log` (min 3058 ms in `base-rpm-dialog-actions-test.log`, max 3231 ms in `base-rpm-strace-destroy-test.log`).
- Check counts (`11`, `11`, `21`, `8`, `6`): verified across all `out/*-test.log` files.
- Evidence separation: cleanly distinguishes ASan/UBSan Xvfb runs vs non-ASan RPM + strace vs non-ASan live Qubes OS 4.3.2 dom0 `--replace` (no unpatched live arm; local ping-ignoring window + `vault` `xfce4-terminal`) vs source-read-only `qubes-guid` `read_data()` stall; honestly discloses untested `sys-gui`, Fedora 40, Debian, xfwm4 4.20.0 compilation, live frame colors/titles, multi-monitor, and heap reuse / exploitation.

### 4. Structure, Formatting Prohibitions, `style-check`, and `render_md.py --check`
- `issue-body.md` uses the exact 6 official `QubesOS/qubes-issues` Bug report headings; `issue-title.txt` is symptom-based without a `component:` prefix and ends in `[sec:mid]`.
- `pr-title.txt` matches the commit subject plus `[sec:mid]`.
- `pr-body.md` has zero headings, zero testing narration in visible text (Sentence 3 is the required D4.1 security-grounds "what was shown" clause), places all testing and verification inside `<details><summary><strong>Testing and verification</strong></summary>` with plain trace folds below, and puts `Fixes QubesOS/qubes-issues#ISSUE_NUM` directly above the disclosure line.
- Prohibition scan across all 5 files:
  - KSM prose: 0 hits
  - Hostnames (`test-host`, `build-host`, etc.): 0 hits
  - Internal IDs (`W7-1-02`, `W712`, `st_...`, `/srv/lanes`, `/tmp/deep-races`): 0 hits
  - Semicolons in prose: 0 hits (only inside C code fences in `issue-body.md`)
  - Em-dashes / en-dashes: 0 hits
  - Bold-headed bullets: 0 hits
  - Emojis / non-ASCII characters: 0 hits
  - `"shape review"` phrasing: 0 hits
- Independent `/root/.omo/agent/skills/qubes-description-quality/tools/style-check`:
  - `issue-body.md`: `result: 0 failures, 0 warnings` (exit 0; 615 visible words)
  - `pr-body.md`: `result: 0 failures, 0 warnings` (exit 0; 293 visible words)
  - `README.md`: `result: 0 failures, 0 warnings` (exit 0; 1461 visible words)
- Independent `python3 /srv/lanes/tools/render_md.py --check`:
  - `issue-body.md`: `0 errors, 0 warnings` (exit 0)
  - `pr-body.md`: `0 errors, 0 warnings` (exit 0)
  - `README.md`: `0 errors, 0 warnings` (exit 0)

## Re-Review Scope
After applying the three blocking fixes above, re-run `style-check` and `render_md.py --check` on all three edited Markdown files (`0 failures, 0 warnings` and `0 errors, 0 warnings`) and send back for quick sign-off.
