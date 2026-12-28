# Independent Cross-Family Prose Review: webcam-detach-fix (`QubesOS/qubes-video-companion` `[sec:mid]`)

- **Reviewer:** Gemini 4 Neon (`REV-PROSE-webcam-detach-fix-NEON-20261228`, read-only cross-family review)
- **Date:** 2026-12-28
- **Reviewed files:** `/work/prose/{issue-title.txt,issue-body.md,pr-title.txt,pr-body.md,README.md}`
- **Verdict:** **APPROVE**

All five prose artifacts are factually accurate, grounded in verified source commits, logs, and lane transcripts, free of internal IDs, lab hostnames, and chatbot formatting, and pass both `style-check` (`0 failures, 0 warnings`) and `render_md.py --check` (`0 errors, 0 warnings`). No source or prose files were edited during this review. Three routine pre-posting publisher steps (adding this prose review to the disclosures, staging `review-r2-gemini-neon.md` under `review-gemini-neon.md` rather than the older Round-1 review, and substituting the `PROOF_COMMIT_SHA` / `ISSUE_NUM` / `PR_NUM` placeholders) and two minor non-blocking clarity notes are listed in Section 4.

---

## 1. Factual Accuracy & Ground-Truth Verification

### 1.1 Git SHAs, Tree Hashes, Diff Counts, and Patch Digests

| Artifact / Claim | Prose Value | Independently Verified Ground Truth | Status |
|---|---|---|---|
| Base (`origin/main`) | `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9` (`issue-body.md`, `README.md`; `7ac36a3` in quoted `pr-body.md` log header) | `git rev-parse origin/main` -> `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9` | PASS |
| Release code (`release4.3`, `v4.3.2-1`) | `59c77ad47812a9d540879420c1687540ee093257` (`README.md`) | Verified in `logs/release43-apply.log` and `PROSE` transcript (`v4.3.2-1`); all 4 cited regions match `main` | PASS |
| Commit 1 (production only, unsigned) | `7c59738700514a3ed0301ddc081c1d761c91e6a0` (`7c5973870051` in `pr-body.md` log labels + explicit unsigned note) | `git rev-parse HEAD~1` -> `7c59738700514a3ed0301ddc081c1d761c91e6a0` (tree `d0bffc332fde0c97743361a3930a6a438352ebdc`), subject `Bound webcam attach and lock the sender state` | PASS |
| Commit 2 (tests only, unsigned) | `7903a6c8e7ea1a3cc12aa1300349536839fcf6dc` (`README.md`) | `git rev-parse HEAD` -> `7903a6c8e7ea1a3cc12aa1300349536839fcf6dc`, subject `tests: add unit tests for webcam attach and detach` | PASS |
| Reviewed `HEAD^{tree}` | `28544fc63c66a257f5758f5856ff1cfb081a6896` (`pr-body.md` log header, `README.md`) | `git rev-parse HEAD^{tree}` -> `28544fc63c66a257f5758f5856ff1cfb081a6896` (matches `SUMMARY-R2.md` and `review-r2-gemini-neon.md` SHIP verdict) | PASS |
| Production & test diff counts | `179` lines (`core3ext` 138, `sender/webcam.py` 37, `sender/service.py` 4); tests `327` lines (`README.md`) | `git diff --numstat origin/main..HEAD~1`: `117+21=138`, `33+4=37`, `2+2=4` (sum 179); `HEAD~1..HEAD`: `327+0` | PASS |
| Patch SHA256 digests | `d669ad0d794240b2c67c98a45e2b46bdcdf1f44aa04c85e1a5e210516b125d88` (0001), `3a9bcb1d6c93f77a2319e28339683da4493b64e0bc66e82beab173c9ba9db156` (0002) | Independently hashed `patches/0001-*.patch` and `patches/0002-*.patch` — exact match | PASS |
| `qubes-core-qrexec` parser ref | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (`qrexec/policy/parser.py#L2111-L2121`) | Verified locally in `/work/repos/qubes-core-qrexec`: lines 2111–2121 are `load_policy_dirs()` sorting files by basename across policy directories | PASS |

### 1.2 Inline Code Snippets & Permalinks (`issue-body.md`)

- `sender/webcam.py#L179-L194` at `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9`: inline Python snippet matches `git show` lines 179–194 **byte-for-byte**.
- `qubes-rpc/services/qvc.WebcamDetach#L10-L21` at `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9`: verified exact pidfile check and `kill` range.
- `core3ext/qvc/__init__.py#L363-L372` at `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9`: inline Python snippet matches `git show` lines 363–372 **byte-for-byte**.
- `core3ext/qvc/__init__.py#L198-L206` at `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9`: verified exact `allow_qrexec_call()` definition and `finally: os.unlink(fname)`.
- `qubes-core-qrexec` `qrexec/policy/parser.py#L2111-L2121` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`: verified exact `load_policy_dirs()` range.

### 1.3 Live Qubes OS 4.3.2 (`vivid`) & Supporting Logs

- **Verbatim log verification:** Every line of all quoted log blocks was checked against its source file (`0` mismatched lines):
  - `issue-body.md` (1 log block, 24 lines) vs `live-qubes-4.3.2.log`: exact match.
  - `pr-body.md` live blocks (24, 26, 9, 9 lines) vs `live-qubes-4.3.2.log`: exact match.
  - `pr-body.md` unit/timeout blocks (19, 4, 4, 4 lines) vs `logs/new-tests-on-base.log`, `logs/final-tests-unittest.log`, `logs/proof-dom0-base.log`, `logs/proof-dom0-fix.log`: exact match.
  - `README.md` policy-order block (4 lines) vs `logs/policy-order.log`: exact match.
- **Honest scope and caveats:**
  - Clearly states that `ATTACH_TIMEOUT = 30` was tested via unit tests and the real-extension harness (`30.0s`, `QubesException: Device attach timed out`, `returncode=-9`), while the live Qubes OS 4.3.2 run probed at `T+5s` and `T+15s` and did not wait for the 30-second timeout to expire on the live host.
  - Accurately reports the live before-vs-after observations: concurrent-stream detach bypass on unmodified 4.3.2-1 (`Device '/dev/video0' is busy`, missing `/run/qubes/qvc-webcam-dev-video0`, detach failing with `Error: "'webcam device dev-video0 not attached to ta-qvc-dst'"`, PID `1265` still running) vs patched rejection (`Webcam dev-video0 is already in use`, pidfile kept, clean detach, no sender remaining); detach-while-attaching leaving `10-qvc-*.policy` and the attach process running before vs immediate exit, policy removal, and no sender remaining after; normal attach/detach regression unchanged.
  - Accurately records `DOM0_KSM=0` in `README.md` (`KSM (kernel samepage merging) was off in dom0, as the log line DOM0_KSM=0 shows. The probes at 5 and 15 seconds depend on timing.`), while keeping KSM out of visible PR/issue prose per `qubes-description-quality` D2.5.
  - Honestly notes that the live "after" run applied Commit 1's patch to the installed `4.3.2-1` files (matching the SHA256 digests in `logs/release43-apply.log`), that the hostile-receiver script is not in the log, that starting a stream through the lingering rule after detach was checked via `qrexec`'s parser rather than run live, and that the accepted 1-turn detach-after-return race remains.
  - PR overlap (`QubesOS/qubes-video-companion#52`: 2 of 14 extension hunks and 2 of 3 `sender/webcam.py` hunks failed dry-run; both move `record_connect_state` in `sender/service.py`) and related issue (`QubesOS/qubes-issues#11466`) verified against the `PROSE` transcript and GitHub API checks logged there.
  - All `README.md` rerun commands match the actual CLI interfaces in `proof/{sender-run.sh,dom0-run.py,policy-order-check.py,release43-check.sh}`, and all standalone Python versions (`3.11.18`, `3.12.3`, `3.13.18`), repeat counts (`40` + `25`), mutation counts (`27`), and CI results (`shellcheck` exit 0, `pylint` 10.00/10) match `logs/*.log`.

### 1.4 Model Provenance Verification Against All 7 Lane Transcripts

Every lane session under `/root/.omo/agent/sessions/--srv-lanes-*--/` was inspected turn-by-turn:

| Lane | Session Transcript Model Mix | Matches Prose Disclosures? |
|---|---|---|
| `HUNT-webcam-audit-CONVERTERS-PROXY-20261228` | `ai-gateway/gemini/gemini-4-carbon` (43 assistant turns, 0 subagents) | Yes (`Gemini 4 Carbon`) |
| `TRIAGE-webcam-audit-NEON-20261228` | `ai-gateway/gemini/gemini-4-neon` (28 assistant turns, 0 subagents) | Yes (`Gemini 4 Neon`) |
| `FIX-webcam-detach-fix-QVC-WEBCAM-20261228` | `ai-gateway-anthropic/claude-sonnet-5-6` (turns 1–11: first edits to `sender/webcam.py`, `sender/service.py`, `core3ext/qvc/__init__.py` + local `checks.sh`; 503 failover via `anthropic/claude-sonnet-5-6`) -> `ai-gateway-anthropic/claude-sonnet-5-5` (64 turns: finished R1 patch, all tests/scripts; spawned `gpt-6.3-astra` R1 shape review) | Yes (`Claude Sonnet 5.6 wrote the first draft of the three changed files. Claude Sonnet 5.5 finished it...`; R1 review `GPT 6.3 Astra and Gemini 4 Neon`) |
| `FIX-webcam-detach-fix-QVC-WEBCAM-R2-20261228` | `ai-gateway-anthropic/claude-sonnet-5-6` (turn 1 read-only inspection only -> 503 failover) -> `ai-gateway-anthropic/claude-sonnet-5-5` (116 turns: rewrote patch, all unit tests & proof scripts; attempted subagent reviews refused/503 and counted as not done) | Yes (`Claude Sonnet 5.5 ... rewrote it after the first review`; `Unit tests and scripts: Claude Sonnet 5.5`) |
| `REV-webcam-detach-fix-NEON-20261228` | `ai-gateway/gemini/gemini-4-neon` (20 turns, verdict `REVISE`) | Yes (covered under earlier-version review) |
| `REV-webcam-detach-fix-R2-NEON-20261228` | `ai-gateway/gemini/gemini-4-neon` (18 turns, verdict `SHIP` on tree `28544fc6...`) | Yes (`Code review of the final patch: Gemini 4 Neon`) |
| `PROSE-webcam-detach-fix-QVC-WEBCAM-20261228` | `ai-gateway-anthropic/claude-sonnet-5-6` (turn 1 read-only skills/workdir check -> 503 failover) -> `ai-gateway-anthropic/claude-sonnet-5-5` (114 turns: drafted and verified all 5 prose files) | Yes (`Claude Sonnet 5.5 wrote the text`) |

Note: the prose drafts honestly omit any claim of a prose review since this lane had not run yet (see Publisher Step 1 below).

---

## 2. Hygiene, Structure, and Policy Compliance

- **Internal IDs & lab hostnames:** Regex scan across all five files found **0** matches for `webcam-detach-fix`, `webcam-audit`, `F1`–`F8`, `D1`–`D6`, `X1`, `M00`–`M27`, `build-host`, `test-host`, `host`, `build-host`, `build-host`, `host`, `host`, `host`, IPv4 addresses, or AWS instance IDs.
- **Formatting & banned vocabulary:** **0** em/en dashes, **0** decorative emojis/Unicode arrows, **0** bold-headed bullet lists, **0** banned chatbot vocabulary tells.
- **Titles:**
  - `issue-title.txt`: `A compromised qube can keep using a webcam after the user tries to detach it [sec:mid]` — symptom-focused, no `component:` prefix, ends with `[sec:mid]`.
  - `pr-title.txt`: `Bound webcam attach and lock the sender state [sec:mid]` — matches Commit 1 subject plus `[sec:mid]`.
- **`issue-body.md` structure:** Exact 6 official `QubesOS/qubes-issues` headings (`### Qubes OS release`, `### Brief summary`, `### Steps to reproduce`, `### Expected behavior`, `### Actual behavior`, `### Additional information`); `### Brief summary` is 3 sentences / 61 words with all four security grounds upfront; `@ben-grande` mention not required (verified `git log` on touched files is primarily Marek Marczykowski-Górecki / hippalectryon, not disposables or deferred templates).
- **`pr-body.md` structure:** Concise what-and-why visible prose with zero headings and zero bare testing narration, followed immediately by `<details><summary><strong>Testing and verification</strong></summary>`, then 5 lower-priority plain `<details>` decisive trace folds, then `Fixes QubesOS/qubes-issues#ISSUE_NUM`, then one-sentence AI disclosure.
- **Placeholders:** Consistent across all three Markdown files (`PROOF_COMMIT_SHA` in `issue-body.md` and `pr-body.md` pointing to `proofs/QubesOS__qubes-video-companion__webcam-detach-policy-window-20261228`, `PR_NUM` in `issue-body.md` and `README.md`, `ISSUE_NUM` in `pr-body.md` and `README.md`).

---

## 3. Independent Mechanical Checks

All commands were re-run directly on the exact files in `/work/prose/`:

| File | Command | Result |
|---|---|---|
| `issue-body.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "$(cat issue-title.txt)" issue-body.md` | Exit `0` — `0 failures, 0 warnings` (1 low INFO W7) |
| `pr-body.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind pr-body --repo QubesOS/qubes-video-companion --title "$(cat pr-title.txt)" pr-body.md` | Exit `0` — `0 failures, 0 warnings` |
| `README.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue README.md` (and with `--repo faycalbaklouti/qubes-os-security-lab`) | Exit `0` — `0 failures, 0 warnings` (7 low INFO S2/S3/W7) |
| `issue-body.md` | `python3 /srv/lanes/tools/render_md.py --check issue-body.md` | Exit `0` — `0 errors, 0 warnings` |
| `pr-body.md` | `python3 /srv/lanes/tools/render_md.py --check pr-body.md` | Exit `0` — `0 errors, 0 warnings` |
| `README.md` | `python3 /srv/lanes/tools/render_md.py --check README.md` | Exit `0` — `0 errors, 0 warnings` |

---

## 4. Mandatory Pre-Posting Publisher Steps & Minor Non-Blocking Notes

1. **Update disclosures to record this prose review (before posting):** After this approval, update the trailers (`issue-body.md`: add `, Gemini 4 Neon reviewed the text`; `pr-body.md` and `README.md`: change `Gemini 4 Neon reviewed the patch` to `Gemini 4 Neon reviewed the patch and the text`) and add a `Prose review | Gemini 4 Neon` row to `README.md`'s `Models used` table, then re-run `style-check` and `render_md.py --check`.
2. **Stage the Round-2 code review as `review-gemini-neon.md`:** `README.md` lists `review-gemini-neon.md` as `independent review of the final tree`. In the work directory, `review-gemini-neon.md` is the older Round-1 `REVISE` review; stage `review-r2-gemini-neon.md` (after scrubbing `webcam-detach-fix` and `F1`–`F8`) as `review-gemini-neon.md`, omit `*-round1.log`, scrub `/work` paths from `proof/{dom0-run.py,r2-dom0-probes.py,arms-r2.py}` and `logs/probes-fix*.log` headers, and replace `PROOF_COMMIT_SHA`, `ISSUE_NUM`, and `PR_NUM`.
3. **Minor non-blocking clarity nits (optional):**
   - `issue-body.md` line 28 quotes `Error: "'webcam device dev-video0 not attached to ta-qvc-dst'"` in `### Actual behavior` while `### Steps to reproduce` uses `<receiver>`, and `ta-qvc-dst` is only explained as the receiver inside the collapsed `<details>` fold (line 80). Fine as a verbatim error quote; optionally clarify `(the receiver)` inline if edited during placeholder substitution.
   - `pr-body.md` line 19 and `README.md` line 57 state `13 of the 16 fail for the intended reasons` on unmodified base. Strictly speaking (`SUMMARY-R2.md`), `TC_00_SenderState.test_030_sigterm_during_the_notification` guards a window opened by moving `record_connect_state()` ahead of `Notify.show()` rather than a pre-existing base pidfile leak; non-blocking because the exact 13 failure lines are quoted verbatim right below.
