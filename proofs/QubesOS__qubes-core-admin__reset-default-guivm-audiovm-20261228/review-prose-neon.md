# Independent Cross-Family Prose Review: W10-5-01 (`QubesOS/qubes-core-admin` `[sec:low]`)

- **Date:** `2026-12-28`
- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family review of prose drafted by Claude Sonnet 5.5 after Turn 1 on Claude Sonnet 5.6)
- **Reviewed Artifacts (untouched):**
  - `/work/prose/issue-title.txt`
  - `/work/prose/issue-body.md`
  - `/work/prose/pr-title.txt`
  - `/work/prose/pr-body.md`
  - `/work/prose/README.md`
- **Verdict:** **`CHANGES_NEEDED`** (two independently reproduced blocking factual defects in `issue-body.md` / `README.md`; all formatting, sanitization, `style-check`, and `render_md.py --check` gates pass)

---

## 1. Blocking Defects (Must Fix Before Approval)

### B1. False technical claim about `on_tag_set_or_remove` and `qvm-tags` (`issue-body.md` line 99, `README.md` line 5)

- **Current text:**
  - `issue-body.md` line 99: *"The Admin API refuses to change these tags on any qube except dom0 ([`on_tag_set_or_remove`](https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes/ext/admin.py#L109-L123)), so `qvm-tags` can't remove a stale one."*
  - `README.md` line 5: *"The Admin API refuses to change these tags on any qube except dom0, so a stale tag stays until qubesd restarts or the property is set again."*
- **Why this is wrong (verified against source and executed on `8e45f31d`):**
  - `AbstractQubesAPI.fire_event_for_permission()` (`qubes/api/__init__.py:319-327`) fires `"admin-permission:" + self.method` on **`self.src` (the caller qube)**, not `self.dest` (the target qube).
  - In `qubes/ext/admin.py:109-123`, `on_tag_set_or_remove(self, vm, event, arg, **kwargs)` therefore receives the **calling qube** as `vm`. The check `if arg.startswith(PROTECTED_TAG_PREFIXES) and not isinstance(vm, qubes.vm.adminvm.AdminVM)` blocks **non-dom0 callers** (for example `sys-gui` or a management qube), not calls targeting non-dom0 qubes.
  - Executed directly against `repo-base` (`8e45f31d`):
    - `QubesAdminAPI(app, b"sys-gui", b"admin.vm.tag.Remove", b"test-client", b"guivm-sys-gui").execute(untrusted_payload=b"")` -> raises `PermissionDenied('changing this tag is prohibited by qubes.ext.admin.AdminExtension')`.
    - `QubesAdminAPI(app, b"dom0", b"admin.vm.tag.Remove", b"test-client", b"guivm-sys-gui").execute(untrusted_payload=b"")` (what `qvm-tags` in dom0 runs) -> **succeeds** (`None`), removing `guivm-sys-gui` from `test-client.tags`.
  - Additionally, `PROTECTED_TAG_PREFIXES` (`guivm-`, `audiovm-`, `relayvm-`) did not exist on the live-tested `qubes-core-dom0-4.3.51-1.fc41` (`v4.3.51:qubes/ext/admin.py:80` checked only `arg.startswith("created-by-")`); it landed in commit `b4afe92a` (`v4.3.54` on `release4.3`) / `1f590d4d` on `main`.
- **Required fix:**
  - In `issue-body.md` and `README.md`, state accurately that `on_tag_set_or_remove` refuses changes to `guivm-` and `audiovm-` tags from **any caller except dom0** (since `v4.3.54` / `main`, reflecting that they are system-managed policy tags), and remove the false claim that `qvm-tags` in dom0 cannot remove a stale tag.

### B2. Broken `Steps to reproduce` in `issue-body.md` (lines 13–31) — fails on `main` and `release4.3` (`v4.3.54`–`v4.3.56`)

- **Current text (`issue-body.md` steps 1–2):**
  ```sh
  qvm-create --label red test-gui-audio
  qvm-create --label red test-client
  qvm-start test-gui-audio test-client
  ...
  qubes-prefs default_guivm test-gui-audio
  qubes-prefs default_audiovm test-gui-audio
  ```
- **Why this fails (verified against source and executed on `8e45f31d`):**
  - A freshly created `test-gui-audio` AppVM inherits `default_guivm` (`property_is_default("guivm") == True`) and `default_audiovm` (`property_is_default("audiovm") == True`).
  - Commit `b4afe92a` (`v4.3.54`–`v4.3.56` on `origin/release4.3`) / `1f590d4d` (`origin/main`) added `GUI.on_property_pre_set_default_guivm` (`qubes/ext/gui.py:81-93`). Executing `app.default_guivm = test_gui_audio` without first pinning `test-gui-audio.guivm = "dom0"` immediately raises:
    `qubes.exc.QubesValueError: Loops in guivm are unsupported`
  - Executing `app.default_audiovm = test_gui_audio` without pinning `test-gui-audio.audiovm = "dom0"` also sets `test-gui-audio` as its own AudioVM (`audiovm-test-gui-audio` on itself).
  - Even on older `v4.3.51` (which lacked commit `b4afe92a`), leaving `test-gui-audio` inheriting `default_guivm` creates a GuiVM self-loop that commit `b4afe92a` notes crashes `qubesd` at load.
  - Both our own unit tests (`qubes/tests/app.py:1534,1550`) and `scripts/probe_reset.py:72` explicitly pin the provider qube's `guivm` and `audiovm` to `dom0` before setting `default_guivm` / `default_audiovm`.
  - Violates `qubes-description-quality` D3.5 (steps must work verbatim when pasted by a maintainer) and `qubes-maintainer-review` 0b.9.
- **Required fix:**
  - Pin `test-gui-audio`'s own GUI and audio qube to `dom0` before Step 2:
    ```sh
    qvm-prefs test-gui-audio guivm dom0
    qvm-prefs test-gui-audio audiovm dom0
    ```

---

## 2. Verified Factual Accuracy Audit (`PASS` on all remaining claims)

### 2.1 Git SHAs, Trees, Line Counts, and Precedent `#944`
Verified directly in `/work/repo`, `repo-arm1`, `repo-arm3`, and `qubes-core-qrexec`:
- `origin/main` base: `8e45f31d198d5e70a991e77ab38395ea60424ada` (exact match).
- Commit 1 (`HEAD~1`, production only): `d0ecfaf196256034e751ceeb86293a57d85c2d92`, tree `c89ee0dca1dcfceb759611f87e0385467b507084`, `qubes/ext/gui.py` (+7) and `qubes/ext/audio.py` (+9), 16 insertions total (exact match).
- Commit 2 (`HEAD`, tests only): `9b2bad537f559117d4024f0fa57b96beb4562b4b`, `qubes/tests/app.py` (+32) (exact match).
- Reviewed `HEAD^{tree}`: `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8` (exact match).
- Arm 1 & Arm 3 tree (`main` + tests only / `HEAD` with Commit 1 reverted): `209311b532beccd4df2ca7ecf10d090261558f1b` (exact match).
- Sibling `qubes-core-qrexec` HEAD: `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (exact match).
- `QubesOS/qubes-core-admin#944`: verified merge commit `fd8f8d83` (`Merge remote-tracking branch 'origin/pr/944'`), commit `6d07c2cf` (`app: apply default_netvm and clockvm resets like a set`) (exact match).
- `origin/release4.3` (`315b21a3`, `v4.3.56`): independently verified `git apply -C1` of patch 1 applies cleanly and both `qubes/ext/gui.py` and `qubes/ext/audio.py` compile with `py_compile`.

### 2.2 Inline Python Snippets and Permalinks
- **Inline Python snippets in `issue-body.md`:**
  - `qubes/ext/gui.py#L132-L143` at `8e45f31d198d5e70a991e77ab38395ea60424ada`: **byte-for-byte exact match**.
  - `qubes/ext/audio.py#L147-L158` at `8e45f31d198d5e70a991e77ab38395ea60424ada`: **byte-for-byte exact match**.
- **All 9 GitHub code permalinks verified against exact line contents:**
  - `QubesOS/qubes-core-admin` at `8e45f31d198d5e70a991e77ab38395ea60424ada`:
    - `qubes/api/admin.py#L439-L450` (`property_reset` / `_property_reset` calling `delattr`)
    - `qubes/__init__.py#L283-L314` (`Property.__delete__` firing `property-reset:`)
    - `qubes/ext/gui.py#L132-L143` (`on_property_set_default_guivm`)
    - `qubes/ext/audio.py#L147-L158` (`on_property_set_default_audiovm`)
    - `qubes/ext/admin.py#L109-L123` (`on_tag_set_or_remove` — line range valid; interpretation error covered in B1)
  - `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` at `823040c351e11457354cc77341d99be059f5213c` (`release4.3` v4.3.19):
    - `qvm/template-gui.jinja#L16-L28` (`GetImageRGBA`, `ClipboardCopy`, `ClipboardPaste`, `StartApp`, `SyncAppMenus`, etc. for `@tag:guivm-{{ vmname }}`)
    - `qvm/template-gui.jinja#L53-L59` (`admin-local-rwx` for `@tag:guivm-{{ vmname }}`)
    - `qvm/sys-audio.sls#L44-L59` (`50-sys-audio.policy` read-only Admin API rules for `@tag:audiovm-sys-audio`)
    - `pillar/qvm/sys-gui.sls#L1-L3` (`admin-global-permissions: 'rwx'`)

### 2.3 Live Qubes OS 4.3.2 Observations, Hashes, and Honest Caveats
Verified directly against `/work/live-qubes-4.3.2.log`, `prose/logs/live-qubes-4.3.2.log`, and `git show v4.3.51:...`:
- Package versions (`qubes-core-dom0-4.3.51-1.fc41.noarch`, `python3-qubesadmin-4.3.35-1.fc41.noarch`) and `DOM0_KSM=0` (`README.md` states *"KSM was off in dom0, which matters for timing and memory accounting and not for this test"*; omitted from visible `pr-body.md` per D2.5): exact match.
- Stock `v4.3.51` SHA-256s (`fa23a879...` for `gui.py`, `e9a1b897...` for `audio.py`) match `git show v4.3.51:...` and both baseline and post-cleanup rollback hashes in `live-qubes-4.3.2.log`.
- Patched SHA-256s (`8d8b993c...` for `gui.py`, `980d3597...` for `audio.py`) independently reproduced via `git apply -C1` of Commit 1 onto `v4.3.51` (plain `git apply` fails as stated; reduced-context `gui.py` handler lands at line 152 right after `on_domain_start` at line 135, as `README.md` states).
- Before vs after observations (`PREFS_AFTER_RESET=audio:dom0 gui:dom0`; before `audiovm-<old> guivm-<old>` and `317`, after `audiovm-dom0 guivm-dom0` and `0`; explicit-override qube `EXP_TAGS_AFTER_RESET` unchanged in both runs): exact match.
- Honest `SystemInfoCache` caveat: both `pr-body.md` and `README.md` accurately state that the live `qubesd.sock` one-liner failed with `JSONDecodeError` in both phases and that `SystemInfoCache` refresh is covered by `test_210_default_guivm_reset` (unit test) and offline probe, not the live run.
- Scrubbing diff of `prose/logs/live-qubes-4.3.2.log` vs `live-qubes-4.3.2.log`: verified **exactly 5 lines** changed (lines 39, 45, 47, 50, 68), matching `README.md`'s line-by-line table verbatim.
- Unit tests, mutations, whole suite, lints, offline probe, and all 17 co-located files under `prose/logs/` and `prose/scripts/`: every count and quoted error line matches the raw logs verbatim.

### 2.4 Model Provenance Against All Five Lane Transcripts
Audited every `message_end`, `model_changed`, `retry_fallback_applied`, and `tool_execution_start` event across all five `out.jsonl` transcripts:
- **`HUNT-W10-5-SALT-QREXEC-DOM0-20261228`:** 47/47 assistant `message_end` events on `ai-gateway/gemini/gemini-4-carbon`, 0 fallbacks. Matches `README.md`.
- **`TRIAGE-W10-5-NEON-20261228`:** 30/30 assistant `message_end` events on `ai-gateway/gemini/gemini-4-neon`, 0 fallbacks; rated `sec:low` with the 3 pre-filing requirements stated in `README.md`. Matches `README.md`.
- **`FIX-W10-5-01-DEFAULT-RESET-20261228`:** Turn 1 (`ai-gateway-anthropic/claude-sonnet-5-6`) -> HTTP 503 (`all_keys_exhausted`); Turn 2 (`anthropic/claude-sonnet-5-6`) -> HTTP 503; Turns 3–157 (155 replies) on `ai-gateway-anthropic/claude-sonnet-5-5` wrote all code, tests, commits, and `SUMMARY.md`. Subagent `st_01a2bd70` (`category: deep`, `openai/gpt-6.3-astra` -> `chatgpt-subscription/gpt-6.3-astra`) ran Round 1 (`shrink` on `f3518c62...`) and Round 2 (`ship` on `ac88ec7c...`). Matches `README.md` and `pr-body.md`.
- **`REV-W10-5-01-NEON-20261228`:** 22/22 assistant `message_end` events on `ai-gateway/gemini/gemini-4-neon`, 0 fallbacks, `SHIP` on `ac88ec7c...`. Matches `README.md` and `pr-body.md`.
- **`PROSE-W10-5-01-DEFAULT-RESET-20261228`:** Turn 1 on `ai-gateway-anthropic/claude-sonnet-5-6` (`stop=toolUse`: opening message, `todo(init)`, initial skill/dir reads); Turn 2 (`ai-gateway-anthropic/claude-sonnet-5-6`) -> HTTP 503; Turn 3 (`anthropic/claude-sonnet-5-6`) -> HTTP 503; Turns 4–127 (124 replies) on `ai-gateway-anthropic/claude-sonnet-5-5` verified facts and wrote every output file. Matches `README.md`.
- **Live Qubes OS 4.3.2 run:** outside the five transcripts; accurately reported as an AI session whose model is not recorded in those transcripts.
- **Note for post-revision update:** Once the blocking defects are fixed and re-reviewed, update `README.md`'s `Review of the text` row (currently `None yet.`) and `pr-body.md`'s disclosure trailer to include `Gemini 4 Neon` as reviewer of the text (and any revision pass model).

---

## 3. Sanitization, Structure, Formatting, and Placeholders (`PASS`)

- **Internal IDs:** Zero matches for `W10-5-01`, `W10_5_01`, `w10501`, or other wave/lane IDs across all 5 prose files and all 17 staged files under `prose/logs/` and `prose/scripts/`.
- **Lab hostnames & paths:** Zero matches for `build-host`, `test-host`, `perf*bm`, `host`, `host`, `/tmp/deep-races`, `/srv/lanes`, or `/srv/qubes-lab` anywhere under `prose/`. Ephemeral throwaway test VM names (`ta-rst-srv`, `ta-rst-app`, `ta-rst-exp`) appear only on the proof page (`README.md`) and raw proof log (`prose/logs/live-qubes-4.3.2.log`), never in `issue-body.md` or `pr-body.md` (including folds).
- **Banned phrases & formatting tells:** Zero matches across all 5 files for chatbot vocabulary, bold-headed bullet lists, em/en dashes, decorative emojis, arrows, or smart quotes.
- **Official `QubesOS/qubes-issues` structure (`issue-body.md`):**
  - Exact 6 official headings in order: `### Qubes OS release`, `### Brief summary` (3 sentences, 64 words), `### Steps to reproduce`, `### Expected behavior`, `### Actual behavior`, `### Additional information`.
  - Title (`issue-title.txt`): 81 chars before `[sec:low]`, no `component:` prefix; matches `"Minor bug report (Markdown template)"` (`P: minor`).
  - D3.10 `@ben-grande` check: checked `git log -n 20 --format=%an` across all 5 cited files (`gui.py` 3/20, `audio.py` 2/20, `admin.py` 3/20, `__init__.py` 0/20, `ext/admin.py` 5/20) and not disposable/deferred-template scope -> mention not required.
- **PR body structure (`pr-body.md`):**
  - Title (`pr-title.txt`): exact Commit 1 subject + ` [sec:low]`.
  - Zero headings and zero bare testing narration above the fold.
  - Bold `<details><summary><strong>Testing and verification</strong></summary>` first, followed by 3 plain lower-priority trace folds (`Before`, `After`, `Unit tests`), then `Fixes QubesOS/qubes-issues#ISSUE_NUM` and one-sentence disclosure last.
- **Placeholders:** Consistent across all files:
  - `PROOF_COMMIT_SHA`: identical URL `https://github.com/faycalbaklouti/qubes-os-security-lab/tree/PROOF_COMMIT_SHA/proofs/QubesOS__qubes-core-admin__reset-default-guivm-audiovm-20261228` in `issue-body.md` and `pr-body.md`.
  - `ISSUE_NUM`: `QubesOS/qubes-issues#ISSUE_NUM` in `pr-body.md` and `README.md`.
  - `PR_NUM`: `QubesOS/qubes-core-admin#PR_NUM` in `issue-body.md` and `README.md`.

---

## 4. Independent Mechanical Checks (`PASS`)

Ran both checkers independently on all three Markdown files:

1. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "Resetting the default GUI or audio qube leaves the old qube's tags on other qubes [sec:low]" /work/prose/issue-body.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (710 visible words; 8 low-level INFO prompts only).
2. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Apply default_guivm and default_audiovm resets like a set [sec:low]" /work/prose/pr-body.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (247 visible words; 2 low-level INFO prompts only).
3. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue /work/prose/README.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (1966 visible words; 15 low-level INFO prompts only).
4. `python3 /srv/lanes/tools/render_md.py --check` on `issue-body.md`, `pr-body.md`, and `README.md`:
   - Exit code `0` on all three: `0 errors, 0 warnings`.

---

## 5. Non-Blocking Polish & Duplicate-PR Policy Gate

1. **Inaccurate wording `"shortened to roles"` (`issue-body.md` line 50 and `pr-body.md` line 32):** `ta-rst-srv` (10 characters) was replaced with `test-gui-audio` (14 characters), which is longer, not shorter. Reword to `"replaced with role names"` during the revision pass.
2. **Duplicate open PR `QubesOS/qubes-core-admin#1061` (seconding `NOTE-DUPLICATE-PR-1061.md`):** Independently verified from `PROSE-W10-5-01` transcript lines 11330 and 11636 that `QubesOS/qubes-core-admin#1061` (by `alex-schose`, opened 2026-12-26 on the same base `8e45f31d`) is open and fixes the same two reset handlers (and applying both patches leaves two handlers per reset event). Per `AGENTS.md` (no duplicate submissions) and `qubes-maintainer-review` 0b.3 (do not compete with an open PR fixing the same problem), recommend withholding our competing PR, filing `QubesOS/qubes-issues` with `"Minor bug report (Markdown template)"` (`[sec:low]`) pointing to `QubesOS/qubes-core-admin#1061`, and replacing `#PR_NUM` with `#1061` in `issue-body.md` and `README.md` (if the orchestrator decides not to open our PR).
3. **Minor wording polish (fix in the same revision pass):**
   - `pr-body.md` line 55: `"All three runs used this command from the repository root:"` precedes three targeted runs plus a fourth `"Whole suite"` block that ran `qubes/tests` without `-k 'test_210 or test_211'`. Change to `"The three targeted runs used this command from the repository root:"`.
   - `README.md` line 104: `logs/final2-lint.sh` ran `black -l80 --check --extend-exclude artifacts/ qubes` (the table currently omits `--extend-exclude artifacts/`).
   - `README.md` scrubbed-logs note: optionally add one sentence noting that 9 unit-test/probe logs in `logs/` had their private mount prefix (`/mnt/.../`) trimmed to relative `repo.../` on one warning line each, and `scripts/probe_reset.py` dropped the internal job ID from its docstring.
   - Update `README.md`'s `Review of the text` row and `pr-body.md`'s disclosure trailer to name `Gemini 4 Neon` as text reviewer once the revised prose is re-reviewed and approved.
