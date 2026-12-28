# Independent Cross-Family Prose Review (Round 2 Final Sign-Off): W7-1-01 (`QubesOS/qubes-gui-daemon` `[sec:high]`)

Reviewer: Gemini 4 Neon (read-only cross-family review; no draft, log, or repository files modified)
Date: 2026-12-28
Verdict: **APPROVE**

## Summary

All four Round-1 blocking findings (`B1`–`B4`) from `review-prose-neon.md` are cleanly resolved across `issue-body.md`, `pr-body.md`, `README.md`, and staged `prose/logs/live-qubes-4.3.2.log`, along with all five Round-1 non-blocking notes (`NB1`–`NB5`). All three Markdown files independently pass both `style-check` (`0 failures, 0 warnings`) and `render_md.py --check` (`0 errors, 0 warnings`), all quoted code and log lines match their sources verbatim, all relative proof links resolve, and the git repository (`HEAD` `5af77b969986bf3e03af52ba9c1546d624912494`, tree `8ef8e0af5a793b502a78eabbf32694080daa19d0`) is untouched.

---

## Blocker Resolution Verification (`B1`–`B4`)

### B1. `XEMBED_FOCUS_IN` permalink in `issue-body.md` — RESOLVED (PASS)
- `issue-body.md` line 64 now links to:
  `https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/gui-daemon/xside.c#L2962-L2969`
- Verified against `git show 04fa479dd3b6aa5e76117cc73a5cbdb287743fc6:gui-daemon/xside.c`:
  - Line 2962: `} else if (ev->data.l[1] == XEMBED_FOCUS_IN) {`
  - Line 2969: `        write_message(g->vchan, hdr, keys);`
  - Line 2970 (excluded): `        hdr.type = MSG_FOCUS;`
- `EnterNotify` (`#L2489-L2495`, inline C snippet byte-for-byte identical) and `FocusIn` (`#L2550-L2556`) remain exact.

### B2. Untested guest wording in `pr-body.md` and `README.md` — RESOLVED (PASS)
- `pr-body.md` line 19 clarifies the live test ran against `"one whose Linux \`qubes-gui\` agent logs every message qubes-guid sends it"` (matching live log line 89: `/usr/bin/qubes-gui -d 0`).
- `pr-body.md` line 25 (`Testing and verification` fold) now states: `"Not tested live: typing in dom0 (the state is read from the same X server), an HVM guest with the stubdomain GUI agent, Alt+Tab under a live xfwm4, and \`release4.3\`..."`
- `README.md` line 32 (`What each piece of evidence shows` table) now states: `"Alt+Tab under a live xfwm4, an HVM guest with the stubdomain GUI agent"`.
- Zero stale `"Linux or HVM guest with the stubdomain agent"` or `"Linux guest with the stubdomain agent"` phrasing remains in any file.

### B3. Internal IDs / hostnames scrubbed and quoted live traces verbatim — RESOLVED (PASS)
- Case-insensitive scan across all 12 staged/public files under `prose/` (`issue-title.txt`, `issue-body.md`, `pr-title.txt`, `pr-body.md`, `README.md`, `logs/live-qubes-4.3.2.log`, `logs/xvfb-tests-branch.log`, `logs/xvfb-tests-branch-asan-ubsan.log`, `logs/xvfb-tests-origin-main.log`, `tests/vchan_tap.c`, `style-check.log`, `render-md.log`) found **0 hits** for `w711`, `W7_1_01`, `W7-1-01`, `test-host`, `build-host`, `build-host`, `build-host`, `host`, `host`, `host`, `host`, `/srv/lanes`, `/tmp/deep-races`, `disp\d+`, IPv4 addresses, or AWS instance IDs.
- Line-by-line diff of original `/work/live-qubes-4.3.2.log` (206 lines) vs staged `prose/logs/live-qubes-4.3.2.log` (206 lines) confirms **exactly 6 lines differ** (L9, L88, L145, L151, L201: `qubes-guid-w711-patched` -> `qubes-guid-patched`; L202: `LIVE_W7_1_01_COMPLETE` -> `LIVE_RUN_COMPLETE`), matching `README.md` line 46 (`"Six lines differ from the original, and nothing else changed."`).
- Verbatim check of every quoted log line in strict line order:
  - `issue-body.md` (`Actual behavior`, 12 lines): all 12 lines match `prose/logs/live-qubes-4.3.2.log` L42–L63 **exact**, with the omitted `VCHAN_MSG_CROSSING` lines noted immediately below.
  - `pr-body.md` (`Before:` fold, 25 non-`...` lines): all 25 lines match `prose/logs/live-qubes-4.3.2.log` L3–L84 **exact** in order; every gap is marked with `...` and explained in the caption.
  - `pr-body.md` (`After:` fold, 19 non-`...` lines): all 19 lines match `prose/logs/live-qubes-4.3.2.log` L9–L201 **exact** in order, including restored `END_PID=192798 END_EXE=/tmp/qubes-guid-patched` (L201); every gap is marked with `...` and explained in the caption.
  - Keypress counts independently recounted from `prose/logs/live-qubes-4.3.2.log`: 4 `VCHAN_MSG_KEYPRESS` lines after `MARK FOCUS_IN_WHILE_SHIFT_S_HELD` and 7 after `MARK NORMAL_TYPING_AND_FOCUS_OUT` (11 total) in both stock and patched phases, matching the fold captions.
  - `pr-body.md` (`Xvfb tests` fold): runner command `python3 -B -m unittest qubesguidaemon.tests.test_keymap_notify -v` matches `r2/run_arm.sh`; all three output blocks match `prose/logs/xvfb-tests-branch.log`, `prose/logs/xvfb-tests-branch-asan-ubsan.log`, and `prose/logs/xvfb-tests-origin-main.log` **exact** (verified SHA-256 byte-identical to `arms-r2/logs/{new,new-san,base}.log`).
  - `README.md` SHA-256 block: both lines match `prose/logs/live-qubes-4.3.2.log` L8–L9 **exact**.
  - Throwaway qube names (`ta-km-victim`, `ta-km-attacker`) were also removed from `pr-body.md` folds (`NB5`).

### B4. Model provenance across `issue-body.md`, `pr-body.md`, and `README.md` — RESOLVED (PASS)
Re-audited all 9 lane transcripts (`out.jsonl`) and all 3 council rounds (`/srv/lanes/council/FIX-W7-1-01-KEYMAP-LEAK-20261228/round-{1,2,3}`):

| Step / Lane | Verified transcript & council record | `README.md` / `pr-body.md` / `issue-body.md` | Result |
|---|---|---|---|
| Finding (`HUNT-W7-1-GUI-WM-20261228`) | `gemini-4-carbon`: 54 turns (`53 toolUse, 1 stop`), 0 errors; independent of 2026-12-24 `QUBES-VER-KEYMAP-SOL` | `README.md` & `issue-body.md`: Gemini 4 Carbon | PASS |
| Triage (`TRIAGE-W7-1-NEON-20261228`) | `gemini-4-neon`: 27 `toolUse` + 1 `content_filter` error (T28) -> `gemini-4-carbon`: 11 turns (wrote triage notes) | `README.md`: Gemini 4 Neon, then Gemini 4 Carbon after content-filter error; `issue-body.md`: Gemini 4 Neon and Carbon | PASS |
| Patch & tests R1 (`FIX-...-20261228`) & R2 (`FIX-...-R2-20261228`) | R1: `claude-sonnet-5-6` 11 `toolUse` + 2 x 503 (`ai-gateway-anthropic`, `anthropic`) -> `claude-sonnet-5-5` 146 turns; R2: `claude-sonnet-5-6` 1 `toolUse` + 2 x 503 (`ai-gateway-anthropic`, `anthropic`) -> `claude-sonnet-5-5` 124 turns | `README.md`: Sonnet 5.6 read code/notes, 2 provider errors per round, Sonnet 5.5 wrote all code and tests; `pr-body.md`: Claude Sonnet 5.6/5.5 | PASS |
| Patch review (Council R1–R3, `REV-W7-1-01-NEON`, `REV-W7-1-01-R2-NEON`) | 4 versions: Council R1 `gpt-6.3-astra` (blocking); Council R2 `gpt-6.3-astra` (failed/refused 0) + `gemini-4-neon` (blocking); Council R3 `gpt-6.3-astra` (ship) + `REV` R1 `gemini-4-neon` (20 turns, REVISE); Final tree `REV` R2 `gemini-4-neon` (24 turns, SHIP) | `README.md`: 4 versions, Astra on 1st & 3rd (no review on 2nd), Neon on 2nd, 3rd & final (passed); `pr-body.md`: GPT 6.3 Astra reviewed the patch, Gemini 4 Neon reviewed both | PASS |
| Live run & `vchan_tap.c` | Outside the 9 lane transcripts (model unrecorded) | All 3 files: an AI session (model unrecorded in `README.md`) | PASS |
| Prose R1 (`PROSE-...-20261228`) & R2 (`PROSE-...-R2-20261228`) | R1: `claude-sonnet-5-6` 29 `toolUse` + 4 `Cyber safeguards` refusals -> `claude-sonnet-5-5` 49 turns; R2: `claude-sonnet-5-6` 1 `toolUse` + 2 x 503 (`ai-gateway-anthropic`, `anthropic`) -> `claude-sonnet-5-5` 70 turns | `README.md`: Sonnet 5.6 read/checked facts with 4 refusals in R1 and 2 provider errors in R2, Sonnet 5.5 wrote and revised every file; `issue-body.md` & `pr-body.md`: Claude Sonnet 5.6/5.5 | PASS |
| Prose review (`REV-PROSE-W7-1-01-NEON-20261228`, plus this R2 sign-off) | R1: `gemini-4-neon` (9 turns, `CHANGES_NEEDED`); R2: `gemini-4-neon` (`APPROVE`) | `README.md` table: `Review of the text \| Gemini 4 Neon, of the first version. This text applies its findings.`; `README.md` closing line covers all 4 models + finding/triage/patch/review/text + live check; `pr-body.md` credits `Gemini 4 Neon reviewed both` | PASS |

- `issue-body.md`'s closing line (`Written with AI assistance: Gemini 4 Carbon found the bug, Gemini 4 Neon and Carbon triaged it, Claude Sonnet 5.6/5.5 wrote the text, an AI session ran the live check, with no check by hand.`) is 35 words (the `style-check` S6 ceiling), satisfies Round-1 B4 (`credit Gemini 4 Neon and Gemini 4 Carbon for triage, and Claude Sonnet 5.6 and 5.5 for text (and Gemini 4 Neon for review if included)`) and `AGENTS.md` / `qubes-description-quality` D2.1 #6, while `pr-body.md` and `README.md` explicitly credit `Gemini 4 Neon` for prose review.

---

## Independent Tool Verification

| Tool & Invocation | Exit Code | Result |
|---|---|---|
| `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "$(cat issue-title.txt)" issue-body.md` | `0` | `0 failures, 0 warnings` (741 visible words; 70 chars before `[sec:high]`) |
| `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind pr-body --repo QubesOS/qubes-gui-daemon --title "$(cat pr-title.txt)" pr-body.md` | `0` | `0 failures, 0 warnings` (359 visible words; 52 chars before `[sec:high]`) |
| `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue README.md` | `0` | `0 failures, 0 warnings` (1329 visible words) |
| `python3 /srv/lanes/tools/render_md.py --check issue-body.md` | `0` | `0 errors, 0 warnings` |
| `python3 /srv/lanes/tools/render_md.py --check pr-body.md` | `0` | `0 errors, 0 warnings` |
| `python3 /srv/lanes/tools/render_md.py --check --repo-root prose/ README.md` | `0` | `0 errors, 0 warnings` |

Note on `README.md` and `--sec`: running `style-check --kind issue` (the documented command for proof READMEs in `AGENTS.md`) returns `0 failures, 0 warnings`. Passing `--sec` triggers a mechanical regex mismatch only because `first_block()` inspects paragraph 1 (`Finding:`) where `"received"` is not in `SEC_ELEMENTS`'s verb regex, while paragraph 2 immediately below explicitly states all four grounds (`Security grounds: ... Shown: ...`).

---

## Additional Round-2 Checks (No Regressions)

- **NB1–NB5 all resolved cleanly:** `"twice after the focus mark, once when the pointer enters and once when the focus arrives"` (`README.md`), `"orchestrating"` removed (`issue-body.md`, `README.md`), omitted crossing lines explained (`issue-body.md`, `pr-body.md`), Xvfb runner command and decisive unittest lines added (`pr-body.md`), throwaway qube names removed from PR folds (`pr-body.md`), `Expected behavior` accurately reflects retained pointer modifier masks (`issue-body.md`).
- **Formatting & hygiene:** `0` non-ASCII bytes in all 5 text files; `Brief summary` is 3 sentences / 61 words; all 5 relative links in `README.md` resolve to existing files in `prose/`; `PROOF_COMMIT_SHA`, `ISSUE_NUM`, `PR_NUM` placeholders are consistent.
- **Publisher reminder (non-blocking):** Replace `PROOF_COMMIT_SHA`, `ISSUE_NUM`, and `PR_NUM` before publishing; do not copy `prose/review-prose-neon.md` or `prose/review-prose-r2-neon.md` into the public proof folder (they cite internal audit IDs). Optionally append the Round-2 sign-off note (`"first and second versions"`) to the `Review of the text` row in `README.md` if desired during staging (same model, Gemini 4 Neon).
