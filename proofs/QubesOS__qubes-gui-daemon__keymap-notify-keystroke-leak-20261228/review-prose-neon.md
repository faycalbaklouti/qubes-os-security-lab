# Independent Cross-Family Prose Review: W7-1-01 (`QubesOS/qubes-gui-daemon` `[sec:high]`)

Reviewer: Gemini 4 Neon (read-only cross-family review; no draft or repository files modified)
Date: 2026-12-28
Verdict: **CHANGES_NEEDED**

## Summary

The prose drafts in `/work/prose/` (`issue-title.txt`, `issue-body.md`, `pr-title.txt`, `pr-body.md`, `README.md`) pass both `style-check` (`0 failures, 0 warnings`) and `render_md.py --check` (`0 errors, 0 warnings`), have accurate core SHAs/trees/binary hashes, clean formatting, exact 6 official `qubes-issues` headings, and a clear 30-second structure.

However, four concrete blocking defects require revision before publishing or posting:
1. **B1 (`issue-body.md`):** The `XEMBED_FOCUS_IN` GitHub permalink (`#L2963-L2970`) is off by +1 line at commit `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` (omits the `XEMBED_FOCUS_IN` condition on line 2962 and includes `hdr.type = MSG_FOCUS;` on line 2970).
2. **B2 (`pr-body.md`, `README.md`):** Stale wording carried over from pre-live `SUMMARY-R2.md` misstates the untested guest type as `"a Linux or HVM guest with the stubdomain agent"` (`pr-body.md`) and `"a Linux guest with the stubdomain agent"` (`README.md`), contradicting the live Linux AppVM run and Qubes architecture.
3. **B3 (`pr-body.md`, staged `prose/logs/live-qubes-4.3.2.log`):** Internal audit IDs (`w711` in `/tmp/qubes-guid-w711-patched`, three times in `pr-body.md` and six times in `prose/logs/live-qubes-4.3.2.log`; plus `=== LIVE_W7_1_01_COMPLETE ===` in `prose/logs/live-qubes-4.3.2.log`) leak into public artifacts, and line 72 of `pr-body.md` edits a quoted log line non-verbatim (`END_EXE=...` instead of `END_PID=192798 END_EXE=...`).
4. **B4 (`README.md`, `issue-body.md`, `pr-body.md`):** Model provenance omits active/fallback models recorded in the lane transcripts: `Claude Sonnet 5.6` ran 29 successful turns and hit 4 refusal fallbacks in `PROSE-W7-1-01-KEYMAP-LEAK-20261228` before `Claude Sonnet 5.5` wrote the files, yet is omitted from `README.md`'s per-step table; `issue-body.md` omits `Gemini 4 Carbon` from triage (11 turns after `Gemini 4 Neon`'s `content_filter`, writing the triage output); `pr-body.md` omits `GPT 6.3 Astra` (Round-1 council reviewer) and the prose review model; and `README.md`'s closing disclosure omits triage, patch review, and the live run listed in its own table.

---

## Blocking Findings

### B1. Off-by-one `XEMBED_FOCUS_IN` permalink in `issue-body.md`
- **Location:** `issue-body.md` line 57:
  `[XEMBED_FOCUS_IN](https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/gui-daemon/xside.c#L2963-L2970)`
- **Verified against `git show 04fa479dd3b6aa5e76117cc73a5cbdb287743fc6:gui-daemon/xside.c`:**
  ```c
  2962:     } else if (ev->data.l[1] == XEMBED_FOCUS_IN) {
  2963:         struct msg_hdr hdr;
  2964:         struct msg_focus k;
  2965:         char keys[32];
  2966:         XQueryKeymap(g->display, keys);
  2967:         hdr.type = MSG_KEYMAP_NOTIFY;
  2968:         hdr.window = 0;
  2969:         write_message(g->vchan, hdr, keys);
  2970:         hdr.type = MSG_FOCUS;
  ```
- Line 2962 (`else if (ev->data.l[1] == XEMBED_FOCUS_IN)`) is excluded, while line 2970 (`hdr.type = MSG_FOCUS;`) belongs to the subsequent focus message rather than `MSG_KEYMAP_NOTIFY`. (By contrast, `#L2489-L2495` and `#L2550-L2556` are exact.)
- **Required fix:** Update the permalink to `#L2962-L2969`.

### B2. Inaccurate "Not tested live" guest wording in `pr-body.md` and `README.md`
- **Locations:**
  - `pr-body.md` line 34 (`Testing and verification` fold): `Not tested live: typing in dom0 (the state is read from the same X server), a Linux or HVM guest with the stubdomain agent, Alt+Tab under a live xfwm4, and release4.3 ...`
  - `README.md` line 32 (`What each piece of evidence shows` table): `Alt+Tab under a live xfwm4, a Linux guest with the stubdomain agent`
- **Evidence:** The live Qubes OS 4.3.2 test ran on two Fedora/Linux AppVMs using the Linux GUI agent (`/usr/bin/qubes-gui -d 0`, `live-qubes-4.3.2.log` line 89). Standard PVH Linux AppVMs do not use the stubdomain GUI agent; HVM guests do. Writing `"a Linux or HVM guest with the stubdomain agent"` (and in `README.md`, `"a Linux guest with the stubdomain agent"`, dropping HVM entirely) is a stale merge from pre-live `SUMMARY-R2.md` and misstates both what was tested and Qubes architecture.
- **Required fix:** Change both occurrences to `"an HVM guest with the stubdomain GUI agent"` (or `"an HVM guest using the stubdomain GUI agent"`).

### B3. Internal audit ID leak (`w711`, `W7_1_01`) and non-verbatim log line edit
- **Locations:**
  - `pr-body.md` lines 59, 60, 72 (`After:` fold):
    - `af56600488f2656b2298c3c701ddd3e2acb56c8de7a6602a95445aff15a4bba1  /tmp/qubes-guid-w711-patched`
    - `VERIFIED_PATCHED_PID=192798 EXE=/tmp/qubes-guid-w711-patched`
    - `END_EXE=/tmp/qubes-guid-w711-patched`
  - Staged `prose/logs/live-qubes-4.3.2.log`: `w711` appears 6 times (lines 9, 88, 145, 151 x2, 201) and `=== LIVE_W7_1_01_COMPLETE ===` appears on line 202.
- **Why this blocks:**
  1. `w711` and `W7_1_01` are internal audit IDs (`W7-1-01`). `AGENTS.md` rule 5, `qubes-description-quality` D2.5 / D6 #8, and the review criteria require zero internal audit IDs anywhere in public posts and folds (`style-check` missed them because its regex checks only hyphenated `W\d+-\d+-\d+`).
  2. Line 72 of `pr-body.md` (`END_EXE=/tmp/qubes-guid-w711-patched`) is **not a verbatim line** from `live-qubes-4.3.2.log`, where line 201 reads `END_PID=192798 END_EXE=/tmp/qubes-guid-w711-patched`.
  3. In addition, the `After:` fold silently omits the 11 `VCHAN_MSG_KEYPRESS` lines after `MARK FOCUS_IN_WHILE_SHIFT_S_HELD` and `MARK NORMAL_TYPING_AND_FOCUS_OUT` (and the second `VCHAN_MSG_CROSSING` per key) without `...` or mentioning those omissions in the note underneath, making `MARK NORMAL_TYPING_AND_FOCUS_OUT` look empty of keypresses directly below the claim `"The same 11 key messages reached the qube in both runs"`.
- **Required fix:**
  - Remove `/tmp/qubes-guid-w711-patched` (or scrub `w711` cleanly with a one-line redaction note, and scrub `w711` / `LIVE_W7_1_01_COMPLETE` in `prose/logs/live-qubes-4.3.2.log` before staging to the public proof repo, noting the redaction in `README.md`).
  - Keep every quoted line in `pr-body.md` verbatim (`END_PID=192798 END_EXE=...` if kept) and mark omitted keypress/crossing lines with `...` or explicitly state in the caption which lines were omitted (or include the `VCHAN_MSG_KEYPRESS` count/excerpt so the normal-typing claim is directly backed in the fold).

### B4. Model provenance mismatches against the actual lane transcripts
Verified directly from `out.jsonl` for all 7 lanes and `/srv/lanes/council/FIX-W7-1-01-KEYMAP-LEAK-20261228/`:

| Step / Lane | Actual models in transcript / council record | Current prose claim | Status |
|---|---|---|---|
| Finding (`HUNT-W7-1-GUI-WM-20261228`) | `ai-gateway::gemini/gemini-4-carbon` (54 turns) | `issue-body.md` & `README.md`: Gemini 4 Carbon | Match |
| Triage (`TRIAGE-W7-1-NEON-20261228`) | `gemini-4-neon` (27 turns, then `content_filter` at T28) -> `gemini-4-carbon` (11 turns; wrote `triage-w7-1-neon.{md,json}` & `STATUS`) | `README.md`: Gemini 4 Neon, with Gemini 4 Carbon; **`issue-body.md`: Gemini 4 Neon only** | **Mismatch in `issue-body.md`** |
| Patch & tests (`FIX-...` R1 & R2) | R1: `claude-sonnet-5-6` (11 turns, then 503 fallback) -> `claude-sonnet-5-5` (145 turns, all code/test edits); R2: `claude-sonnet-5-6` (1 turn, then 503 fallback) -> `claude-sonnet-5-5` (124 turns, all R2 edits) | `pr-body.md` & `README.md`: Claude Sonnet 5.6 and 5.5 | Match |
| Patch review (`council` R1-R3, `REV-W7-1-01-NEON`, `REV-W7-1-01-R2-NEON`) | Council R1: `gpt-6.3-astra` (blocking); R2: `gpt-6.3-astra` (failed/refused), `gemini-4-neon` (blocking); R3: `gpt-6.3-astra` (ship); `REV` R1: `gemini-4-neon` (20 turns, REVISE); `REV` R2: `gemini-4-neon` (24 turns, SHIP) | `README.md`: GPT 6.3 Astra and Gemini 4 Neon on first version, Gemini 4 Neon on final tree; **`pr-body.md`: Gemini 4 Neon only** | **Partial omission in `pr-body.md`** |
| Live run (`live-qubes-4.3.2.log`, `vchan_tap.c`) | Outside the 7 lane transcripts (orchestrating session, model unrecorded in those transcripts) | `README.md` / `issue-body.md` / `pr-body.md`: unrecorded AI session | Match (honest) |
| Prose drafting (`PROSE-W7-1-01-KEYMAP-LEAK-20261228`) | `claude-sonnet-5-6` (29 successful tool-use turns across T01-T33 verifying skills/commits/permalinks/logs/tap build, 4 `Cyber safeguards` refusals) -> `claude-sonnet-5-5` (49 turns, drafted and wrote all prose files) | **`README.md`, `issue-body.md`, `pr-body.md`: Claude Sonnet 5.5 only (omits Sonnet 5.6)** | **Mismatch across all 3 files** |
| Prose review (`REV-PROSE-W7-1-01-NEON-20261228`) | `ai-gateway::gemini/gemini-4-neon` | Not yet reflected in `README.md` table or `pr-body.md` disclosure | Add during revision pass |

- **Why this blocks:** `AGENTS.md` rule 4 & 6 require every model that did part of a step, refusal fallbacks included, to be listed on the proof page, and PR disclosures to match the proof page's per-step table (naming code/prose writers and cross-family reviewers). Omitting `Claude Sonnet 5.6` from `PROSE` (29 turns + 4 refusal fallbacks) is also directly inconsistent with crediting `Claude Sonnet 5.6` on `FIX-R1`/`FIX-R2` (11 and 1 read/plan turns before 503 fallback). In addition, `README.md`'s closing `Written with AI assistance:` sentence omits triage, patch reviews, and the live run listed in the table directly above it.
- **Required fix:**
  - `README.md` table: list `Claude Sonnet 5.6 (verification/prep before refusal fallback) and Claude Sonnet 5.5 (drafting)` for the prose step, and add a row for `Prose review | Gemini 4 Neon` once revised and approved. Align `README.md`'s closing `Written with AI assistance:` sentence with its table.
  - `issue-body.md`: credit `Gemini 4 Neon and Gemini 4 Carbon` for triage, and `Claude Sonnet 5.6 and 5.5` for text (and `Gemini 4 Neon` for review if included).
  - `pr-body.md`: name `Claude Sonnet 5.6 and 5.5` for patch and text, `GPT 6.3 Astra and Gemini 4 Neon` for patch review (noting Gemini 4 Neon on the final tree and prose review), and the AI session for the live check.

---

## Non-Blocking Notes (Recommended in the Same Revision Pass)

1. **`README.md` line 41 (`"twice around the focus mark"`):** In `live-qubes-4.3.2.log`, `VCHAN_MSG_KEYMAP_NOTIFY keycodes=39,50` appears once after `MARK victim_key=Shift_L+s` and **twice after** `MARK FOCUS_IN_WHILE_SHIFT_S_HELD` (once on `EnterNotify` before `VCHAN_MSG_CROSSING`, once on `FocusIn` before `VCHAN_MSG_FOCUS`). `"twice after the focus mark (on enter and on focus)"` is more precise.
2. **Process vocabulary (`"orchestrating AI session"`):** `issue-body.md` line 74 and `README.md` line 70 say `"an orchestrating AI session"`. Using `"an AI session"` (as `pr-body.md` already does) avoids internal-process vocabulary.
3. **Elision clarity in `Before:` / `Actual behavior`:** Both `issue-body.md` and `pr-body.md` omit the two `VCHAN_MSG_CROSSING win=0xe00003` lines between each `VCHAN_MSG_KEYMAP_NOTIFY` and the next `MARK` without noting that crossing lines were omitted. Adding a brief 3-word note (`crossing lines omitted`) makes the excerpt unambiguous.
4. **`pr-body.md` `Xvfb tests` fold:** Currently contains a hand-formatted summary table rather than the unittest command and decisive output lines (`python3 -m unittest discover -s qubesguidaemon/tests -p test_keymap_notify.py -v`, `Ran 6 tests ... OK` / `FAILED (failures=6)`). Adding the command and decisive lines better matches `qubes-description-quality` D2.6.
5. **Throwaway qube names in `pr-body.md` folds (`D2.5`):** Visible prose in `issue-body.md` and `pr-body.md` is already free of `ta-km-victim` / `ta-km-attacker`, and `README.md` documents them as throwaway test qubes. If scrubbing `pr-body.md`'s folds for B3, keeping the role-only framing cleanly separated is worth preserving.

---

## Verified Accurate (Passed Checks)

| Check | Evidence | Result |
|---|---|---|
| Base commit SHA | `git rev-parse origin/main` = `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` | PASS |
| Commit 1 SHA & tree | `7d6bf1ff55b2d78c0d2ebcf6a26727f3b56151f7`, tree `7125faa6445c6252431863fa0071dc4be33c6854` (`gui-daemon/xside.c` only) | PASS |
| Commit 2 SHA | `5af77b969986bf3e03af52ba9c1546d624912494` (`qubesguidaemon/tests/` only) | PASS |
| Exact reviewed tree | `git rev-parse HEAD^{tree}` = `8ef8e0af5a793b502a78eabbf32694080daa19d0` | PASS |
| Patched & stock binary SHA-256 | Patched `af56600488f2656b2298c3c701ddd3e2acb56c8de7a6602a95445aff15a4bba1` (Fedora 41, gcc 14.3.1, built twice bit-identical); stock `9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e` | PASS |
| Historical commit `f6f4595b63` | `git show f6f4595b63` confirms #366 and `EnterNotify` addition | PASS |
| Inline C snippet & `EnterNotify` / `FocusIn` permalinks | Byte-for-byte match at `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6:gui-daemon/xside.c` `#L2489-L2495` and `#L2550-L2556` | PASS (`#L2963-L2970` FAIL -> B1) |
| Live Qubes OS 4.3.2 observations | `qubes-gui-dom0-4.3.18-1.fc41`, `xfwm4-4.18.0-4.fc41`, Xen `4.19.5`, `DOM0_KSM=0` (stated in `README.md`, properly omitted from `pr-body.md` per `D2.5`), keycodes `s=39, e=26, c=54, r=27, t=28, Shift_L=50`, `39,50` before vs `0` leaked on crossings, `50` on `FocusIn`, 11 `VCHAN_MSG_KEYPRESS` in both phases, `keycodes=NONE` on `FocusOut`, `POST_CLEAN_TA_VMS=NONE` | PASS |
| Xvfb / mutant / `xfwm4` / RPM / `black` / Python claims | Matches `SUMMARY-R2.md`, `EVIDENCE-R2.md`, `review-r2-gemini-neon.md` (6/6 HEAD & ASan/UBSan, 0/6 base & reverted, 10 mutants fail 1-4 tests, 9/9 `test_mic`, `black -l80` clean, 8 RPMs) | PASS |
| Titles & tags | `issue-title.txt` (70 chars before `[sec:high]`, no `component:` prefix); `pr-title.txt` (`xside: send only held modifiers in MSG_KEYMAP_NOTIFY [sec:high]`, exact Commit 1 subject) | PASS |
| Official 6 `qubes-issues` headings & `Brief summary` | Exact 6 headings in order; `Brief summary` is 3 sentences, 61 words | PASS |
| `pr-body.md` structure & two-tier folds | Zero headings, zero bare testing prose above folds, bold `<details><summary><strong>Testing and verification</strong></summary>` first, three plain folds below, `Fixes QubesOS/qubes-issues#ISSUE_NUM`, closing disclosure | PASS |
| Placeholders consistency | `PROOF_COMMIT_SHA`, `ISSUE_NUM`, `PR_NUM` used consistently across all three Markdown files | PASS |
| Lab hostnames, formatting, banned phrases, D3.10 `@ben-grande` check | Zero lab hostnames (`build-host`, `test-host`, etc.), zero IPs/AWS IDs, zero em/en dashes, zero emojis, zero non-ASCII, zero bold bullets, zero banned chatbot words; 0 of last 20 commits on `gui-daemon/xside.c` by ben-grande | PASS (internal ID `w711`/`W7_1_01` -> B3) |
| Independent `style-check` (all 3 Markdown files) | `issue-body.md`: `0 failures, 0 warnings` (`rc=0`); `pr-body.md`: `0 failures, 0 warnings` (`rc=0`); `README.md`: `0 failures, 0 warnings` (`rc=0`) | PASS |
| Independent `render_md.py --check` (all 3 Markdown files) | `issue-body.md`, `pr-body.md`, `README.md`: `0 errors, 0 warnings` (`rc=0` each) | PASS |
