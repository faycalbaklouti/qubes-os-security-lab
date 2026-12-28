# Independent Cross-Family Prose & Mail Review (Round 2 Final Sign-Off): W10-3-02 & W10-3-01 (`libxl_qmp.c` & `libxl_pci.c`)

- **Reviewer model**: `ai-gateway/gemini/gemini-4-neon` (cross-family against Claude Sonnet 5.5 / 5.6 prose writer)
- **Date**: 2026-12-28
- **Scope**: Strict read-only Round 2 re-review of `/work/prose/` (`mail-a-body.txt`, `mail-b-body.txt`, `issue-a-body.md`, `issue-b-body.md`, `README.md`, plus title/subject files, staged `patches/`, `logs/`, and `tests/`) against `/work/prose/review-prose-neon.md`, `/srv/lanes/PROSE-W10-3-XEN-LIBXL-R2-20261228/r2-changes.diff`, lane transcripts (`REV-PROSE-W10-3-NEON-20261228`, `PROSE-W10-3-XEN-LIBXL-R2-20261228`), and independent `style-check` and `render_md.py --check` runs.
- **Verdict**: **`APPROVE`**

No reviewed file was edited, no subagents were spawned, and nothing was pushed, mailed, or posted externally.

---

## 1. Resolution of Round 1 Blockers & Required Updates

| Item | Target | Verification Result | Status |
| --- | --- | --- | --- |
| **B1** | `mail-a-body.txt:84-85`, `issue-a-body.md:95` | `mail-a-body.txt` now reads *"The proposed fix calls the callback only when a command is pending, that is when the ev isn't Connected."* `issue-a-body.md` now reads *"The fix calls the callback only when a command is pending, and changes 9 lines."* (consistent with lines 44 and 68 describing the `Connected` state). Verified against `prose/patches/staging/0001-libxl-don-t-call-the-libxl__ev_qmp-callback-twice.patch` (`connected = ev->state == qmp_state_connected; ... if (!connected) ev->callback(egc, ev, NULL, rc);`). Zero remaining occurrences of `"only when no command is pending"`. | **PASS** |
| **B2** | `issue-a-body.md:89` | Now reads *"Grounds for the security label: the attacker controls the QEMU in the device-model stubdomain, for example after escaping from the HVM qube into QEMU."* Unambiguous escape direction and consistent with `README.md:17` and Qubes terminology. | **PASS** |
| **R1 (Provenance)** | `README.md:223-225` and disclosure trailers across all 5 files | `README.md` `## Models used` records Round 1 prose review (`Gemini 4 Neon, 19 replies, no fallback` — verified against `/srv/lanes/REV-PROSE-W10-3-NEON-20261228/out.jsonl`: 19 assistant `message_end` events on `ai-gateway/gemini/gemini-4-neon`, 0 fallbacks, `STATUS: CHANGES_NEEDED`) and Round 2 revision (`Claude Sonnet 5.5 made every change. Claude Sonnet 5.6 made the opening reply, then two provider errors (HTTP 503), one on each route, ended its turns.` — verified against `/srv/lanes/PROSE-W10-3-XEN-LIBXL-R2-20261228/out.jsonl`: `ai-gateway-anthropic/claude-sonnet-5-6` ran 1 opening `toolUse` with `['todo', 'eval']` only + 1 HTTP 503 `error`, `anthropic/claude-sonnet-5-6` hit 1 HTTP 503 `error`, and `ai-gateway-anthropic/claude-sonnet-5-5` completed 52 replies = 51 `toolUse` + 1 `stop`). All 5 files' `Written with AI assistance:` trailers now include `Gemini 4 Neon reviewed the text`. | **PASS** |
| **R1 (URLs & patch links)** | `mail-a-body.txt`, `mail-b-body.txt`, `issue-a-body.md`, `issue-b-body.md` | Both mails now include direct `blob/PROOF_COMMIT_SHA/.../patches/staging/...` patch URLs matching exact filenames and verified SHA-256 digests (`63087491...` for Patch A, `7504f6b4...` for Patch B). `mail-b-body.txt:17` replaced `QubesOS/qubes-issues#9971` with full URL `https://github.com/QubesOS/qubes-issues/issues/9971`. Zero GitHub shorthands remain in either mail. Both issues now link directly to both `staging` and `qubes-4.19.6` patch files. | **PASS** |
| **R1 (No-embargo, trailers & hygiene)** | All 269 staged files under `prose/` | Line 1 of both `mail-a-body.txt` and `mail-b-body.txt` explicitly reads `This report is for public disclosure. I am not requesting an embargo.` Regex scan across all 269 staged files (excluding review/check logs) found **0** `Signed-off-by:` trailers, **0** `Co-authored-by:` trailers, **0** internal IDs (`W10-3*`, `X44-*`, `XV-025`, `XL-031*`), **0** lab hostnames or paths (`aws*`, `test-host`, `xenlab`, `deep-races-20261227`, `/srv/`), and **0** `TODO`/`TBD` markers. | **PASS** |

---

## 2. Verification of Additional Round 2 Changes

1. **Verbatim before/after log excerpts added to `mail-a-body.txt` and `mail-b-body.txt`:**
   - `mail-a-body.txt:65-69` (5 unpatched lines) verified character-for-character and in line order against `prose/logs/staging-base/pci-add-device-add-error-then-eof.log` (lines 2, 4, 5, 6, 8).
   - `mail-a-body.txt:73-74` (`KEY ao_rc 0`, `KEY etimes_violations 0`) verified verbatim against `prose/logs/staging-fixA/pci-add-device-add-error-then-eof.log` (lines 7, 12).
   - `mail-b-body.txt:72-74` (3 unpatched lines) verified verbatim and in order against `prose/logs/staging-base/stubdom-leak-guest-stage-fails.log` (lines 27, 28, 30).
   - `mail-b-body.txt:79-80` (2 patched lines) verified verbatim and in order against `prose/logs/staging-fixB2/stubdom-leak-guest-stage-fails.log` (lines 28, 30).
2. **Brief summary polish in `issue-b-body.md:7`:**
   - Tightened from 67 words to 60 words (4 sentences, matching `issue-a-body.md`'s 60 words) while retaining all four security-ground slots, harness-only scope honesty, and Xen reporting status.
3. **Plain-text email line wrapping:**
   - Every prose line in `mail-a-body.txt` and `mail-b-body.txt` is `<= 72` columns. The only lines over 72 columns are raw URLs (`mail-a-body.txt:3,91`; `mail-b-body.txt:3,104`), verbatim indented log lines (`mail-a-body.txt:65-69`; `mail-b-body.txt:72,73,79`), and the single-line `Written with AI assistance:` disclosure trailer (`mail-a-body.txt:100`; `mail-b-body.txt:113`, required on one line for `style_check.py`).
4. **Patch SHA-256 checksums (`prose/patches/SHA256SUMS`):**
   - All four staged patch files (`staging/` and `qubes-4.19.6/` for Patch A and Patch B) match `SHA256SUMS` and contain zero `Signed-off-by:` trailers.

---

## 3. Independent Mechanical Checks (`style-check` and `render_md.py --check`)

All eight commands were executed independently in this session and passed cleanly:

1. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind mail /work/prose/mail-a-body.txt`
   - Exit code `0` -> `result: 0 failures, 0 warnings` (968 visible words; `[low]` INFO prompts only)
2. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind mail /work/prose/mail-b-body.txt`
   - Exit code `0` -> `result: 0 failures, 0 warnings` (1113 visible words; `[low]` INFO prompts only)
3. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "A failed QMP connection during PCI hot-attach can make libxl use freed memory [sec:low]" /work/prose/issue-a-body.md`
   - Exit code `0` -> `result: 0 failures, 0 warnings` (721 visible words; `[low]` INFO prompts only)
4. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "A failed PCI hot-attach leaves the stubdomain with access to the device [sec:low]" /work/prose/issue-b-body.md`
   - Exit code `0` -> `result: 0 failures, 0 warnings` (849 visible words; `[low]` INFO prompts only)
5. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue /work/prose/README.md`
   - Exit code `0` -> `result: 0 failures, 0 warnings` (2008 visible words; `[low]` INFO prompts only)
6. `python3 /srv/lanes/tools/render_md.py --check /work/prose/issue-a-body.md`
   - Exit code `0` -> `0 errors, 0 warnings`
7. `python3 /srv/lanes/tools/render_md.py --check /work/prose/issue-b-body.md`
   - Exit code `0` -> `0 errors, 0 warnings`
8. `python3 /srv/lanes/tools/render_md.py --check /work/prose/README.md`
   - Exit code `0` -> `0 errors, 0 warnings`

---

## 4. Publishing-Time Housekeeping Notes (Non-Blocking)

- Replace `PROOF_COMMIT_SHA` in `mail-a-body.txt`, `mail-b-body.txt`, `issue-a-body.md`, and `issue-b-body.md`, and `ISSUE_A_NUM` / `ISSUE_B_NUM` in `README.md`, when committing the proof folder and filing upstream.
- At the same publishing pass, `README.md:225` (`| Review of the revised text | Not done yet. |`) can be updated to record this Round 2 `APPROVE` sign-off by Gemini 4 Neon.
- Live Qubes OS 4.3.2 / booted Xen verification remains a separate upstream-filing gate per `triage-w10-3.json` and `review-gemini-neon.md`; the prose itself states the harness-only scope plainly and accurately.

---

## 5. Verdict

**`APPROVE`** — All Round 1 blockers (`B1`, `B2`), `R1` updates, polish additions, hygiene scans, `style-check` runs (`0 failures, 0 warnings`), and `render_md.py --check` runs (`0 errors, 0 warnings`) pass cleanly.
