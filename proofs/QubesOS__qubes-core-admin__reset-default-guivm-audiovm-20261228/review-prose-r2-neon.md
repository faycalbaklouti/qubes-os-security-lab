# Independent Cross-Family Prose Review (Round 2 Final Sign-Off): W10-5-01 (`QubesOS/qubes-core-admin` `[sec:low]`)

- **Date:** `2026-12-28`
- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family final sign-off of Round 2 prose revisions produced in `PROSE-W10-5-01-DEFAULT-RESET-R2-20261228` by Claude Sonnet 5.5 after three read turns on Claude Sonnet 5.6)
- **Reviewed Artifacts (untouched):**
  - `/work/prose/issue-title.txt`
  - `/work/prose/issue-body.md`
  - `/work/prose/pr-title.txt`
  - `/work/prose/pr-body.md`
  - `/work/prose/README.md`
  - All staged artifacts under `/work/prose/logs/` and `prose/scripts/`
- **Verdict:** **`APPROVE`**

---

## 1. Resolution of Round 1 Blocking Defects (`PASS`)

### B1. `on_tag_set_or_remove` non-dom0 caller scope and version boundary (`FIXED`)
- **Verified revised text:**
  - `issue-body.md` line 101: *"The Admin API refuses to set or remove these tags from any qube except dom0 ([`on_tag_set_or_remove`](https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes/ext/admin.py#L109-L123)), so a compromised qube can't change them itself. This check is in `qubes-core-dom0` 4.3.54 and later and on `main`, but not in the 4.3.51 package of the live run."*
  - `README.md` line 5: *"Since `qubes-core-dom0` 4.3.54 and on `main`, the Admin API refuses to set or remove these tags from any qube except dom0, so a compromised qube can't change them itself. A stale tag stays until qubesd restarts, the property is set again, or dom0 removes it."*
- **Independent verification:**
  - Git history confirms `PROTECTED_TAG_PREFIXES` is absent in `v4.3.51` (`4fede15d`) and `v4.3.53` (`47acef6a`), and present in `v4.3.54` (`396a7ecf`), `v4.3.56` (`efd010be`), and `origin/main` (`8e45f31d`).
  - Executed `QubesAdminAPI` directly against `repo-base` (`8e45f31d`):
    - Non-dom0 caller (`test-gui-audio`) calling `admin.vm.tag.Remove` (`guivm-test-gui-audio`) or `admin.vm.tag.Set` (`audiovm-test-gui-audio`) on `test-client`: raises `PermissionDenied: changing this tag is prohibited by qubes.ext.admin.AdminExtension`.
    - `dom0` caller calling `admin.vm.tag.Remove` (`guivm-test-gui-audio`) on `test-client`: succeeds (`None`) and removes the tag (`remaining guivm tags= []`).
  - The false claim that dom0 `qvm-tags` cannot remove a stale tag is gone, and `README.md` explicitly states that dom0 can remove it.

### B2. `Steps to reproduce` in `issue-body.md` (`FIXED`)
- **Verified revised text (`issue-body.md` lines 21-28):**
  ```sh
  qvm-prefs test-gui-audio guivm dom0
  qvm-prefs test-gui-audio audiovm dom0
  qubes-prefs default_guivm test-gui-audio
  qubes-prefs default_audiovm test-gui-audio
  ```
- **Independent verification:**
  - Git history confirms `Loops in guivm are unsupported` (`qubes/ext/gui.py#L81-L93`) landed in `v4.3.54` (`396a7ecf`) and is present on `v4.3.56` (`efd010be`) and `origin/main` (`8e45f31d`), and `guivm` / `audiovm` have no `QubesVMNotHaltedError` check preventing Step 2 after Step 1 starts both qubes.
  - Executed the exact Steps 1-5 sequence with both `test-gui-audio` and `test-client` running (`is_running() == True`):
    - Without pinning `guivm`: raises `QubesValueError: Loops in guivm are unsupported` on `8e45f31d`.
    - With pinning (`test-gui-audio.guivm = dom0`, `test-gui-audio.audiovm = dom0`) while running: succeeds cleanly on both `repo-base` (`8e45f31d`) and `repo` (`HEAD`, `ac88ec7c`).
    - Step 3 on both trees: `test-client` tags = `['audiovm-test-gui-audio', 'guivm-test-gui-audio']`, QubesDB `/qubes-audio-domain-xid` = `'317'`.
    - Step 5 on `repo-base` (`8e45f31d`): defaults report `dom0 dom0`, tags remain stale (`['audiovm-test-gui-audio', 'guivm-test-gui-audio']`), QubesDB stays `'317'`.
    - Step 5 on `repo` (`HEAD`, `ac88ec7c`): defaults report `dom0 dom0`, tags update to `['audiovm-dom0', 'guivm-dom0']`, QubesDB updates to `'0'`.
  - `README.md` (line 66) transparently documents that Step 2's two `qvm-prefs` lines follow the unit tests and the `v4.3.54+` / `main` loop check, and that the live log does not show whether the driver script ran them.

---

## 2. Round 1 Non-Blocking Polish Items (`PASS`)

All Round 1 wording and transparency items were cleanly applied:
- Replaced `"shortened to roles"` with `"replaced with role names"` in `issue-body.md` (line 52) and `pr-body.md` (line 40).
- Corrected `pr-body.md` (line 63) to `"The three targeted runs used this command from the repository root:"`.
- Updated `README.md` (line 106) `black` command to `` `black -l80 --check --extend-exclude artifacts/ qubes` ``.
- Added `README.md` (line 111) note accurately describing the 1-line `DeprecationWarning` mount-prefix scrub across 9 logs (independently diff-verified: exact count = 9: 2 suite logs, 2 probe logs, and 5 of 6 unit test logs, excluding `unit-tests-mutations.txt`) and the `scripts/probe_reset.py` docstring scrub, while `unit-tests-mutations.txt` and all 5 lint logs are byte-identical to their originals (`lint-pylint-main.log == pylint-repo-base.log`).

---

## 3. Sanitization, SHAs/Tree, Structure, and Model Provenance (`PASS`)

### 3.1 Sanitization and Redaction
- Scanned all 5 prose files, commit message files (`c1msg.txt`, `c2msg.txt`, `c1-actual.txt`, `c2-actual.txt`), all 16 files in `prose/logs/`, and `prose/scripts/probe_reset.py`:
  - Zero internal audit/wave IDs (`W10-5-01`, `W10_5_01`, `w10501`, `W10-5`).
  - Zero lab hostnames (`aws`, `build-host`, `build-host`, `build-host`, `test-host`, `host`, `host`, `host`, `amd2`, `host`, `disp4869`, `qdb-test`, `qperf`).
  - Zero private/internal paths (`/tmp/deep-races`, `/srv/lanes`, `/srv/qubes-lab`, `/home/user`, `/root/.omo`, `/mnt/`).
  - Throwaway live test VM names (`ta-rst-srv`, `ta-rst-app`, `ta-rst-exp`) appear only on the proof page (`README.md`) and raw proof log (`logs/live-qubes-4.3.2.log`), never in `issue-body.md` or `pr-body.md` (folds included).
  - Zero em/en dashes, emojis, smart quotes, bold-headed bullet lists, or chatbot vocabulary tells.

### 3.2 Git SHAs, Reviewed Tree, Links, and Structure
Verified directly against `repo`, `repo-arm1`, `repo-arm3`, and `qubes-core-qrexec`:
- `origin/main` base: `8e45f31d198d5e70a991e77ab38395ea60424ada` (exact match).
- Commit 1 (`HEAD~1`): `d0ecfaf196256034e751ceeb86293a57d85c2d92`, tree `c89ee0dca1dcfceb759611f87e0385467b507084` (exact match).
- Commit 2 (`HEAD`): `9b2bad537f559117d4024f0fa57b96beb4562b4b` (exact match).
- Reviewed `HEAD^{tree}`: `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8` (exact match; clean working tree).
- Arm 1 & Arm 3 tree: `209311b532beccd4df2ca7ecf10d090261558f1b` (exact match).
- Sibling `qubes-core-qrexec` HEAD: `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (exact match).
- `pr-title.txt` matches Commit 1 subject + ` [sec:low]` (`Apply default_guivm and default_audiovm resets like a set [sec:low]`).
- Both inline Python snippets in `issue-body.md` (`qubes/ext/gui.py#L132-L143` and `qubes/ext/audio.py#L147-L158` at `8e45f31d`) match source byte-for-byte; all 17 relative links in `README.md` exist on disk.
- `issue-body.md` uses the exact 6 official headings (`### Brief summary` is 3 sentences, 60 words); `pr-body.md` has zero headings above the fold, bold `<summary><strong>Testing and verification</strong></summary>` first, followed by 3 plain trace folds, `Fixes QubesOS/qubes-issues#ISSUE_NUM`, and the one-sentence AI disclosure trailer last.

### 3.3 Faithful Model Provenance
Audited all 7 lane `out.jsonl` transcripts:
- `HUNT-W10-5-SALT-QREXEC-DOM0-20261228`: 47 replies on `ai-gateway/gemini/gemini-4-carbon`, 0 fallbacks. Exact match.
- `TRIAGE-W10-5-NEON-20261228`: 30 replies on `ai-gateway/gemini/gemini-4-neon`, 0 fallbacks. Exact match.
- `FIX-W10-5-01-DEFAULT-RESET-20261228`: 2 HTTP 503 errors on `claude-sonnet-5-6` (`ai-gateway-anthropic` and `anthropic`), 155 replies on `ai-gateway-anthropic/claude-sonnet-5-5`, plus 2 patch review rounds by `GPT 6.3 Astra`. Exact match.
- `REV-W10-5-01-NEON-20261228`: 22 replies on `ai-gateway/gemini/gemini-4-neon`, 0 fallbacks, `SHIP`. Exact match.
- `PROSE-W10-5-01-DEFAULT-RESET-20261228`: 1 read turn on `ai-gateway-anthropic/claude-sonnet-5-6`, 2 HTTP 503 errors on `claude-sonnet-5-6`, 124 replies on `ai-gateway-anthropic/claude-sonnet-5-5`. Exact match.
- `REV-PROSE-W10-5-01-NEON-20261228`: 22 replies on `ai-gateway/gemini/gemini-4-neon`, 0 fallbacks, `CHANGES_NEEDED`. Exact match; `Gemini 4 Neon` is accurately credited for text review in `issue-body.md`, `pr-body.md`, and `README.md`.
- `PROSE-W10-5-01-DEFAULT-RESET-R2-20261228`: 3 `toolUse` turns on `ai-gateway-anthropic/claude-sonnet-5-6` (initial reads and todo setup), 2 HTTP 503 errors on `claude-sonnet-5-6` (`ai-gateway-anthropic` and `anthropic`), and 48 replies on `ai-gateway-anthropic/claude-sonnet-5-5` verifying the source/tests and performing every edit. Exact match to `README.md`'s `Corrections after the review` row.

---

## 4. Independent Mechanical Checks (`PASS`)

Executed independently against the current files:

1. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "Resetting the default GUI or audio qube leaves the old qube's tags on other qubes [sec:low]" /work/prose/issue-body.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (764 visible words; 8 `[low]` INFO prompts only).
2. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Apply default_guivm and default_audiovm resets like a set [sec:low]" /work/prose/pr-body.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (247 visible words; 2 `[low]` INFO prompts only).
3. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue /work/prose/README.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (2204 visible words; 16 `[low]` INFO prompts only).
4. `python3 /srv/lanes/tools/render_md.py --check` on `issue-body.md`, `pr-body.md`, and `README.md`:
   - Exit code `0` on all three: `0 errors, 0 warnings`.

---

## 5. Publisher Handoff Notes (Non-Blocking)

- **Duplicate open PR `QubesOS/qubes-core-admin#1061`:** All three Markdown files transparently disclose `#1061` and warn that only one of the two PRs should merge. If the orchestrator/judge withholds our competing PR per the no-duplicate policy, replace `#PR_NUM` with `#1061` in `issue-body.md` and `README.md` (alongside `PROOF_COMMIT_SHA` and `ISSUE_NUM` substitution).
- **Round 2 review note in `README.md`:** `README.md` line 154 currently ends with *"The corrected text hasn't been reviewed again."*, which was accurate at the moment `PROSE-W10-5-01-DEFAULT-RESET-R2-20261228` finished. Round 2 sign-off (`APPROVE` by Gemini 4 Neon) is now recorded in this file (`review-prose-r2-neon.md`).
