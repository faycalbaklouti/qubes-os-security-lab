# Independent Cross-Family Prose Review: W9-3-01 (`QubesOS/qubes-core-admin-client` + `QubesOS/qubes-core-admin` `[sec:low]`)

- **Reviewer:** Gemini 4 Neon (`REV-PROSE-W9-3-01-NEON-20261228`, read-only cross-family review)
- **Date:** 2026-12-28
- **Reviewed files:** `/work/prose/{issue-title.txt,issue-body.md,pr-client-title.txt,pr-client-body.md,pr-admin-title.txt,pr-admin-body.md,README.md}` plus staged `logs/`, `patches/`, and `tests/`
- **Verdict:** **APPROVE**

All seven prose files (and their staged supporting logs, patches, and scripts) are factually accurate, grounded in verified git commits, logs, and all five lane transcripts, free of internal audit IDs, lab hostnames, and chatbot formatting, and pass both `style-check` (`0 failures, 0 warnings`) and `render_md.py --check` (`0 errors, 0 warnings`) on all four Markdown files. No reviewed prose or repository file was modified during this review. Routine pre-posting publisher steps (adding this prose review to the disclosures, substituting placeholders, and using the Minor bug template for `[sec:low]`) and one optional minor polish note on `README.md` line 54 are listed in Section 4.

---

## 1. Factual Accuracy & Ground-Truth Verification

### 1.1 Git SHAs, Exact Trees, Commit Splits, and Staged Patches

| Artifact / Claim | Prose Value | Independently Verified Ground Truth | Status |
|---|---|---|---|
| `qubes-core-admin-client` base (`main`) | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | `git rev-parse origin/main` = `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | PASS |
| `qubes-core-admin-client` Commit 1 (fix) | `d0f39982b5b3e43b7129a7d21beb5fe60ab2bcf3`, `qubesadmin/device_protocol.py` only | Verified (`+21/-34`, tree `adcf640f10810efeee48dd631ae7c0363ab6c6fd`, subject `Fix parsing of quoted values in device properties`) | PASS |
| `qubes-core-admin-client` Commit 2 (tests) | `4bce5abc5a80f1fa46f2354201109bdaf4dc3425`, `qubesadmin/tests/devices.py` only | Verified (`+43/-1`, subject `tests: add cases for quoted device property values`) | PASS |
| `qubes-core-admin-client` reviewed `HEAD^{tree}` | `132fbb1f122780e5caa2f5c5e47fe500575d87e3` | `git rev-parse HEAD^{tree}` = `132fbb1f122780e5caa2f5c5e47fe500575d87e3` (matches `SUMMARY.md`, council round 3 `TREES.txt`, and `review-gemini-neon.md`) | PASS |
| `qubes-core-admin` base (`main`) | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `git rev-parse origin/main` = `8e45f31d198d5e70a991e77ab38395ea60424ada` | PASS |
| `qubes-core-admin` Commit 1 (fix) | `1e0ab6499af9dd12460660d747e119d9b675ecbf`, `qubes/device_protocol.py` only | Verified (`+21/-34`, tree `36fa7761fee3391908b8e3adbb7f50590fb9a32c`, subject `Fix parsing of quoted values in device properties`) | PASS |
| `qubes-core-admin` Commit 2 (tests) | `27fd04e2a0e8ffc92b02047bbf3e0610404fe790`, `qubes/tests/devices.py` only | Verified (`+47/-0`, subject `tests: add cases for quoted device property values`) | PASS |
| `qubes-core-admin` reviewed `HEAD^{tree}` | `9b0169cc40f77d215731c4599cebd1870b10cbf6` | `git rev-parse HEAD^{tree}` = `9b0169cc40f77d215731c4599cebd1870b10cbf6` (matches `SUMMARY.md`, council round 3 `TREES.txt`, and `review-gemini-neon.md`) | PASS |
| `release4.3` branches affected & tags | Client `v4.3.36` (`57a4b6c`), Admin `v4.3.56` (`315b21a3`); same quote-blind loop on both | Verified in `run/r43/repo-{client,admin}`: `v4.3.36` (`57a4b6c6baff`) and `v4.3.56` (`315b21a3a51e`), both contain `while "='" in ut_rest:` | PASS |
| Staged patches (`prose/patches/{client,admin}/`) | 4 patch files linked in `README.md` | SHA-256 byte-identical to `patches-client/` and `patches-admin/` (`11526c96...`, `98a1ff31...`, `7fcc3b27...`, `16dbe05b...`) | PASS |

### 1.2 Inline Python Snippets & Verified GitHub Permalinks

- `issue-body.md` lines 43–49 (`qubes-core-admin-client` `e25f8150ed9631953c43d79fd1939bcd8ce3d510:qubesadmin/device_protocol.py#L106-L108`): verified byte-for-byte match against `git show`.
- `issue-body.md` lines 53–59 (`qubes-core-admin` `8e45f31d198d5e70a991e77ab38395ea60424ada:qubes/device_protocol.py#L114-L116`): verified byte-for-byte match against `git show`.
- `issue-body.md` line 63:
  - `QubesOS/qubes-linux-utils` `fc2391371f38e23cd996822fb6950a18a0a311db:udev/udev-usb-add-change#L19`: verified line 19 is `DESC="${ID_VENDOR_ID}:${ID_MODEL_ID} ${ID_VENDOR_ENC} ${ID_MODEL_ENC} ${ID_SERIAL_SHORT}"`.
  - `QubesOS/qubes-app-linux-usb-proxy` `7c09f19ec50519fafa578d7edace23e6f8be8760:qubesusbproxy/core3ext.py#L325`: verified line 325 is `def _sanitize(`.
- `README.md` line 7:
  - `QubesOS/qubes-desktop-linux-manager` `29328b587ebcd80ad524d02ff3253600e35747ee:qui/devices/backend.py#L310-L316`: verified lines 310–316 are `@property def is_input_only(self) -> bool:` returning `bool(self._interfaces) and all(interface.category in INPUT_CATEGORIES for interface in self._interfaces)`.

### 1.3 Live Qubes OS 4.3.2 Observations, Reproducer Validity, and R4.4 vs R4.3 Distinction

- **Live Qubes OS 4.3.2 package & file hashes:** Independently extracted `v4.3.51:qubes/device_protocol.py` (`dae2ee1b39cf...`) and `v4.3.35:qubesadmin/device_protocol.py` (`595c1ff93f68...`), applied Commit 1 of each repo, and reproduced the exact patched SHA-256 digests recorded in `live-qubes-4.3.2.log` (`79e53c4ec270...` admin, `738a2123eab4...` client).
- **`DOM0_KSM=0` and live outcomes:** `README.md` explicitly records `DOM0_KSM=0` (and notes it is not relevant to this functional/protocol check), while visible PR/issue prose properly omits KSM per `qubes-description-quality` D2.5. Before/after outcomes match `live-qubes-4.3.2.log` verbatim:
  - Before: `1-1` `Keyboard: SanDisk Corp. Ultra`; `1-2` degraded to `?******: SanDisk Corp. Ultra` (`ifaces=['?******']`, `mfr='x\\'`); `xvdz` prints `DeviceInfo.__init__() got multiple values for argument 'self'` and degrades to `UnknownDevice` (`?******: unknown vendor unknown block device`).
  - After: both `1-1` and `1-2` list as `Keyboard: SanDisk Corp. Ultra` (`ifaces=['Boot Interface Subclass']`, `1-2` `mfr="x' _interfaces="`); `xvdz` lists as `Block_Storage: hosted by test-vm self=` (`type=DeviceInfo`, `ifaces=['Block Device']`, `name='self='`).
  - Rollback verified: `POST_CLEAN_QUBESD=active` and baseline SHA-256 hashes restored.
- **Verbatim trace excerpts:** Checked every `text` fenced block in `issue-body.md` (3 blocks), `pr-client-body.md` (6 blocks), and `pr-admin-body.md` (6 blocks) against the staged files in `prose/logs/`: **15/15** are contiguous verbatim matches.
- **Pasteable reproducer check (`issue-body.md` Steps 1–4):**
  - Verified `qubesdb-cmd.c` (`cmd_write`) accepts multiple `(path, value)` pairs in a single `qubesdb-write` command (`argc % 2` check and `i += 2` loop).
  - Verified `qubesusbproxy/core3ext.py` (`on_device_list_usb`) reads `/qubes-usb-devices/` from any running non-dom0 VM without extra features.
  - Independently executed `prose/tests/qubesdb_entries.py` against base and head trees; output matches `prose/logs/qubesdb-entries-before.txt` and `prose/logs/qubesdb-entries-after.txt` verbatim.
- **Honest R4.4 (`main`) vs R4.3 (`release4.3`) `qui-devices` distinction:** Independently confirmed via `git grep` on `qubes-desktop-linux-manager` that `is_input_only` and `InputDeviceWarning` exist on `origin/main` (8 matches) and are absent on `origin/release4.3` (0 matches). `issue-body.md`, `pr-client-body.md`, and `README.md` accurately restrict the `InputDeviceWarning` drop to `main`, state that it was shown only in a widget-code test (not live), and note that R4.3 lacks that warning.
- **Suite counts, fuzz counts, and relative links:**
  - Verified `admin-suite-without-fix.txt` (43 modules, 1122 passed, 2 failed) and `admin-suite-with-fix.txt` (43 modules, 1126 passed, 2 failed), `client-suite.txt` (910 vs 914, 12 failures, 2 errors), `release4.3-device-tests.txt` (admin 51/55/4 reverted; client 26/30/4 reverted), `static-checks.txt` (`black`, `pylint` 10.00/10, 5/6 whole-package import errors, 4 pre-existing `mypy` errors), and `fuzz-summary.txt` (matching `fuzz.txt` verbatim: `9331`, `2825`, `4166`, `1555`, `67081`, `27081`, `335923`).
  - Verified all 27 relative Markdown links in `README.md` resolve to existing files in `prose/`.
  - Verified the 12-line scrub diff between original `live-qubes-4.3.2.log` and `prose/logs/live-qubes-4.3.2.log` matches `README.md` line 60 (`Twelve lines differ from the original, and nothing else changed`).

### 1.4 Model Provenance Verification Against All Five Lane Transcripts & Council Records

| Step / Lane | Transcript / Council Ground Truth | Matches Prose & `README.md`? |
|---|---|---|
| Finding (`HUNT-W9-3-DOM0-TOOLS-MENU-20261228`) | `ai-gateway/gemini/gemini-4-carbon` (116 assistant turns: 114 `toolUse`, 1 compaction `aborted`, 1 `stop`); reflection `openai/gpt-6-luna-fast` (`no_changes`) | Yes (`Gemini 4 Carbon`) |
| Triage (`TRIAGE-W9-3-NEON-20261228`) | `ai-gateway/gemini/gemini-4-neon` (22 assistant turns: 21 `toolUse`, 1 `stop`); reflection launched (`openai/gpt-6-luna-fast`) | Yes (`Gemini 4 Neon`) |
| Patch, tests & commit messages (`FIX-W9-3-01-DEVICE-PROTOCOL-20261228`) | `ai-gateway-anthropic/claude-sonnet-5-6` wrote v1 (L3612/4889) and round-1 revision (L10588/11045), then 503 (`ai-gateway-anthropic/claude-sonnet-5-6` L15181 -> `anthropic/claude-sonnet-5-6` L15210) -> `ai-gateway-anthropic/claude-sonnet-5-5` (1 ToS block at L15423, then continued on same model for round-2 revision L18682/19487, round-3 checks, and `SUMMARY.md`); reflection run-1 `gpt-6-luna-fast` (`no_changes`), run-2 launched | Yes (exact match in `README.md` table and PR disclosures `Claude Sonnet 5.6/5.5`) |
| Patch review (council rounds 1–3 + `REV-W9-3-01-NEON-20261228`) | Council `/srv/lanes/council/FIX-W9-3-01`: `openai/gpt-6.3-astra` R1 patch (2 blocking), R2 shape (1 blocking, `shrink`), R3 shape (0 blocking, `ship` on exact final trees). Independent review lane `REV-W9-3-01-NEON-20261228`: `ai-gateway/gemini/gemini-4-neon` (31 turns, `SHIP` on exact final trees); reflection `gpt-6-luna-fast` (`no_changes`) | Yes (`GPT 6.3 Astra` 3 rounds + `Gemini 4 Neon` final review) |
| Live Qubes OS 4.3.2 run (`live-qubes-4.3.2.log`) | Run outside the five lane transcripts (model not recorded in those transcripts) | Yes (honestly stated across all four Markdown files) |
| Prose drafting (`PROSE-W9-3-01-DEVICE-PROTOCOL-20261228`) | `ai-gateway-anthropic/claude-sonnet-5-6` ran 1 `toolUse` turn (L150: `todo` + reading skills/listing files), then 2 503 errors (`ai-gateway-anthropic` L335, `anthropic` L361) -> `ai-gateway-anthropic/claude-sonnet-5-5` (137 turns, wrote all prose files and staged logs); reflection launched (`gpt-6-luna-fast`) | Yes (`README.md` table records both Sonnet 5.6 read/list + 2 errors and Sonnet 5.5 writing every file; PR/issue disclosures credit Sonnet 5.5 for writing the text) |

---

## 2. Hygiene, Structure, and Policy Compliance

- **Internal IDs, lab hostnames, IPs, paths:** Scanned all 7 top-level files plus all files under `prose/{logs,patches,tests}/`:
  - **0** occurrences of `W9-3-01`, `W9_3_01`, `W9-3`, lane names (`HUNT-`/`TRIAGE-`/`FIX-`/`REV-`/`PROSE-`), `build-host`, `test-host`, `host`, `build-host`, `build-host`, `host`, `host`, `host`, IP addresses, AWS instance IDs, or local `/srv/`, `/tmp/`, `/home/`, `/root/` paths.
  - Note: `README.md` line 54 mentions the scrubbed throwaway VM name `` `ta-dp-src` `` while explaining the 12-line redaction in `logs/live-qubes-4.3.2.log` (not present in `issue-body.md`, `pr-client-body.md`, `pr-admin-body.md`, or `logs/live-qubes-4.3.2.log`; see Section 4 optional polish note).
- **Formatting & banned vocabulary:** **0** em/en dashes, **0** emojis/non-ASCII characters, **0** bold-headed bullet lists, **0** banned chatbot words or helpdesk openers/closers.
- **Titles & `[sec:low]` tag:**
  - `issue-title.txt`: `A USB device can hide that it is a keyboard in the dom0 device list [sec:low]` (67 chars before tag, symptom-focused, no `component:` prefix).
  - `pr-client-title.txt`: `Fix parsing of quoted values in device properties [sec:low]` (exact Commit 1 subject + tag).
  - `pr-admin-title.txt`: `Fix parsing of quoted values in device properties [sec:low]` (exact Commit 1 subject + tag).
- **`issue-body.md` structure:** Exact 6 official `QubesOS/qubes-issues` headings (`### Qubes OS release`, `### Brief summary`, `### Steps to reproduce`, `### Expected behavior`, `### Actual behavior`, `### Additional information`); `### Brief summary` is 3 sentences / 57 words with clear security grounds upfront; D3.10 `@ben-grande` mention is not triggered (not disposables/deferred templates; `git log -n 20` on `qubesadmin/device_protocol.py` has 0/20 commits by Ben Grande and `qubes/device_protocol.py` has 3/20).
- **PR body structure (`pr-client-body.md`, `pr-admin-body.md`):** Concise visible prose above the folds (what breaks, security grounds, cause/fix, mixed-version backslash caveats, commit split) with zero headings and zero bare testing narration; bold `<details><summary><strong>Testing and verification</strong></summary>` first, followed by 4 lower-priority plain `<details>` decisive trace folds, followed by `Fixes QubesOS/qubes-issues#ISSUE_NUM`, companion link (`Related to` on client, `Requires:` on admin — non-circular and reflects that admin's doubled-backslash encoding requires the fixed client parser), and one-sentence AI disclosure.
- **Placeholder consistency:** `PROOF_COMMIT_SHA` points to the identical proof folder path in `issue-body.md`, `pr-client-body.md`, and `pr-admin-body.md`; `ISSUE_NUM`, `CLIENT_PR_NUM`, and `ADMIN_PR_NUM` are used consistently across `pr-client-body.md`, `pr-admin-body.md`, and `README.md`.

---

## 3. Independent Mechanical Checks

All commands were re-run directly on `/work/prose/`:

| File | Command | Result |
|---|---|---|
| `issue-body.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "$(cat issue-title.txt)" issue-body.md` | Exit `0` — `0 failures, 0 warnings` (4 low INFO) |
| `pr-client-body.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind pr-body --repo QubesOS/qubes-core-admin-client --title "$(cat pr-client-title.txt)" pr-client-body.md` | Exit `0` — `0 failures, 0 warnings` (4 low INFO) |
| `pr-admin-body.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "$(cat pr-admin-title.txt)" pr-admin-body.md` | Exit `0` — `0 failures, 0 warnings` (5 low INFO) |
| `README.md` | `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab README.md` | Exit `0` — `0 failures, 0 warnings` (12 low INFO) |
| `issue-body.md` | `python3 /srv/lanes/tools/render_md.py --check issue-body.md` | Exit `0` — `0 errors, 0 warnings` |
| `pr-client-body.md` | `python3 /srv/lanes/tools/render_md.py --check pr-client-body.md` | Exit `0` — `0 errors, 0 warnings` |
| `pr-admin-body.md` | `python3 /srv/lanes/tools/render_md.py --check pr-admin-body.md` | Exit `0` — `0 errors, 0 warnings` |
| `README.md` | `python3 /srv/lanes/tools/render_md.py --check README.md` | Exit `0` — `0 errors, 0 warnings` |

---

## 4. Pre-Posting Publisher Steps & Minor Non-Blocking Notes

1. **Record this prose review in disclosures before posting:**
   - `README.md`: add a `Review of the prose | Gemini 4 Neon` row to the `Models used` table (and mention prose review in the closing `Written with AI assistance:` line).
   - `issue-body.md`: add `, Gemini 4 Neon reviewed the text` to the closing `Written with AI assistance:` sentence.
   - `pr-client-body.md` and `pr-admin-body.md`: update `Gemini 4 Neon reviewed the patch` to `Gemini 4 Neon reviewed the patch and the text`, then re-run `style-check` and `render_md.py --check`.
2. **Template & placeholder substitution at filing time:**
   - File the `QubesOS/qubes-issues` ticket via GraphQL `createIssue` with `issueTemplate: "Minor bug report (Markdown template)"` (`P: minor`) to match `[sec:low]`.
   - Substitute `PROOF_COMMIT_SHA`, `ISSUE_NUM`, `CLIENT_PR_NUM`, and `ADMIN_PR_NUM` consistently after publishing the proof commit and opening the issue and PRs, and update `issue-body.md` line 68 with the opened PR URLs.
   - Only push signed trees matching `132fbb1f122780e5caa2f5c5e47fe500575d87e3` (`qubes-core-admin-client`) and `9b0169cc40f77d215731c4599cebd1870b10cbf6` (`qubes-core-admin`).
3. **Optional minor polish (`README.md` line 54):** Consider changing ``The original log calls it `ta-dp-src`.`` to `The original log uses a throwaway AppVM name.` when editing `README.md` for placeholder substitution, so the scrubbed throwaway VM name does not reappear in the public proof README.
