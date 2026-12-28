# Independent Cross-Family Prose Review: W11-1-01 (`QubesOS/qubes-builderv2` `[sec:mid]`)

Reviewer: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family from writer Claude Sonnet 5.5 / 5.6)
Date: 2026-12-28
Reviewed directory: `/work/prose/` (no existing files modified)
Verdict: `CHANGES_NEEDED`

## Summary

Factual accuracy, git SHAs, reviewed tree hash (`783fea539031021bb0afdf6fdcf325c13a13f9df`), inline code snippets and commit-SHA permalinks, real `debsign` (`2.23.7ubuntu0.2` and Debian `devscripts` `master` `a743e0eafc5e47def3adc91d9f45f41267de41b0`) before/after results, honest scope statements, five-lane transcript model provenance, hygiene (zero internal IDs, lab hostnames, lab paths, secrets, or banned phrases), relative links in `README.md`, `style-check` (`0 failures, 0 warnings`), and `render_md.py --check` (`0 errors, 0 warnings`) all pass independent verification.

However, the draft requires a small revision pass (`CHANGES_NEEDED`) for one explicit policy blocker and two concrete trace-clarity defects:

## Required Changes (Blockers)

1. **Missing direct links for referenced helper scripts in `issue-body.md` and `pr-body.md` (and `README.md`)**
   - Standing rule (`AGENTS.md`, 24 Dec 2026) and review criteria require direct links whenever unknown helper scripts are referenced; linking only the top-level proof directory is insufficient when reviewers see custom script filenames in command lines.
   - **`issue-body.md` (lines 86-100):** The `<details>` trace invokes `poc_issue_steps.py` (line 91), `builder-podman.yml` (line 94, plus `RESULT variant=attack-base ...` from `pipeline.sh` on line 96), and `poc_sign_deb.py` (line 98), while line 86 only links the top-level `[proof page](...)`. Add direct `blob/PROOF_COMMIT_SHA/proofs/QubesOS__qubes-builderv2__sign-deb-changes-eval-20261228/scripts/...` links for `poc_issue_steps.py`, `poc_sign_deb.py`, and `pipeline.sh` (noting that `pipeline.sh` generates `builder-podman.yml` from `tests/builder-ci.yml` and prints the `RESULT` summary line).
   - **`pr-body.md` (lines 20-70):** The trace folds invoke `poc_sign_deb.py` four times (lines 35, 53, 66, 68), pass `--builder-conf builder-podman.yml` twice (lines 28, 46), and refer to "the script" four times (lines 31, 44, 49, 62) without any direct links to `scripts/poc_sign_deb.py` or `scripts/pipeline.sh` (only the top-level `[proof page]` link appears on line 20). Add direct `blob/PROOF_COMMIT_SHA/.../scripts/...` links for `poc_sign_deb.py` and `pipeline.sh` (inside the bold `Testing and verification` spoiler or right above/within the folds, keeping `style-check` at `0 failures, 0 warnings`).
   - **`README.md` (line 176 and test sections):** Line 176 references `` `python3 scripts/check_page_numbers.py` `` without linking `[scripts/check_page_numbers.py](scripts/check_page_numbers.py)`. Make `scripts/check_page_numbers.py` a direct relative link, and directly link the other proof scripts (`scripts/poc_sign_deb.py`, `scripts/poc_issue_steps.py`, `scripts/pipeline.sh`, `scripts/fuzz_parser_equiv.py`, `scripts/decision_equiv.py`, `scripts/fuzz_real_debsign.py`) where their runs are described, matching how `[reviewer_diff_test.py](scripts/reviewer_diff_test.py)` is already linked.

2. **Misattributed `pipeline.sh` summary line under `$ python3 qb ...` in `issue-body.md` (lines 94-96)**
   - In `issue-body.md`, line 96 (`RESULT variant=attack-base sign_rc=1 marker=CREATED ...`, from `logs/pipeline-sign.log`) is placed immediately below `$ python3 qb ...` and its `debsign:` stderr line with no comment separating them, making it read as stdout of `qb`.
   - Unlike `pr-body.md` (which adds `# summary lines of the script that ran each variant, one qb run per line`), `issue-body.md` omits any label. Add a brief comment line identifying `RESULT variant=...` as `pipeline.sh`'s summary output (matching `pr-body.md`).

3. **Inaccurate truncation comment in `pr-body.md` (lines 44-46)**
   - Line 44 reads `# qb run on a copy of the build output with a command as the dsc name (the script cuts this line at 260 characters)`, directly above a 187-character scrubbed line ending mid-extension at `marker-attack-branch).d` (from `logs/pipeline-sign.log`, where `pipeline.sh:155` applied `cut -c1-260` before lab paths were shortened to `/work`).
   - Meanwhile, the full uncut 327-character `qb` error line is already present in `logs/pipeline-sign-attack-branch.log`:
     `17:20:52 [qb] An error occurred: example-advanced:vm-debian-12.amd64:debian: Unexpected line ' f233c087e0df1dfc4355feca0832940f5d65a954 1155 $(touch${IFS}/work/e2e/marker-attack-branch).dsc' in '/work/e2e/attack-branch/components/example-advanced/1.0.4-1/vm-bookworm/build/qubes-example-advanced_1.0.4-1+deb12u1_amd64.changes'.`
   - Quote the uncut line from `logs/pipeline-sign-attack-branch.log` and drop the misleading `(the script cuts this line at 260 characters)` note.

## Non-Blocking Suggestions (Apply in the Same Revision Pass)

- Link Debian's `scripts/debsign.sh` at `a743e0eafc5e47def3adc91d9f45f41267de41b0` in `pr-body.md` (line 18) and `README.md` (line 53) using the same verified permalink already present in `issue-body.md` (`https://github.com/Debian/devscripts/blob/a743e0eafc5e47def3adc91d9f45f41267de41b0/scripts/debsign.sh#L750-L754`).
- After revising, add a row for this cross-family prose review (`Gemini 4 Neon (xhigh)`) in `README.md`'s Reviews table, reflect it in `pr-body.md`'s one-sentence AI disclosure if desired, and re-run `scripts/check_page_numbers.py`, `style-check`, and `render_md.py --check`.

## Independent Verification Checklist

### 1. Git SHAs, Tree Hash, Snippets, Permalinks, and Patch Parity

| Check | Status | Verified Value / Evidence |
|---|---|---|
| Base commit | PASS | `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03` (`git log` in `repo/`) |
| Commit 1 (fix) | PASS | `896be19280e95e483f76d2287fa9383bcfc23eef` (`qubesbuilder/plugins/sign_deb/__init__.py` `+32/-0`) |
| Commit 2 (tests) | PASS | `c3f96ef01a6ede5a9d72ba5ccfcd622e0e583a9c` (`tests/test_plugins.py` `+99/-0`) |
| Reviewed `HEAD^{tree}` | PASS | `783fea539031021bb0afdf6fdcf325c13a13f9df` (matches `git rev-parse HEAD^{tree}` and `review-gemini-neon.md`) |
| `prose/patches/` parity | PASS | Both `.patch` files are SHA-256 identical to `patches/` (`5df3235ca58547c8`, `22d371c6bcb535b6`) |
| Historical commits cited | PASS | `9716b59262b5fbb0c30ceb4f22c69e0a00a66b2d` and `164abdc99e499ce35d75fb0085aacd19b21516f0` verified in `repo/` |
| `QubesOS/qubes-builderv2` permalinks + snippets | PASS | Verified exact lines at `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03`: `build_deb/__init__.py` L227-236 & L343-351, `sign_deb/__init__.py` L145-148, `sign/__init__.py` L102-103, `README.md` L3-11 & L582, `publish_deb/__init__.py` L228-240 |
| `Debian/devscripts` `debsign.sh` snippet + permalink | PASS | Verified lines 750-754 verbatim in `tools/debsign-upstream-master.sh`; commit `a743e0eafc5e47def3adc91d9f45f41267de41b0` verified via `PROSE` transcript `git ls-remote` output and `logs/debsign-only-check.log` |
| `issue-body.md` reproduction steps | PASS | Verified `tests/builder-ci.yml` (`sign-key.deb`, `example-advanced`, `vm-bookworm`), `tests/gnupg`, default `artifacts` dir (`qubesbuilder/config.py:370`), automatic `init-cache` dependency (`repo/README.md:539-540`), and tested the Step 2 `sed` command directly on `prose/data/qubes-example-advanced_1.0.4-1+deb12u1_amd64.changes` |
| Helper script direct links | FAIL | `poc_issue_steps.py`, `poc_sign_deb.py`, `builder-podman.yml` / `pipeline.sh` lack direct links in `issue-body.md` and `pr-body.md`; `scripts/check_page_numbers.py` unlinked in `README.md:176` |

### 2. Evidence Logs, Triage, Code Review, and Five-Lane Transcript Provenance

| Artifact / Lane | Status | Verified Against Source / Transcript |
|---|---|---|
| `scripts/check_page_numbers.py` | PASS | Ran independently in `prose/`: `FAILURES: 0` across all 78 assertions |
| `triage-w11-1.json` | PASS | `[sec:mid]` downgrade from `[sec:high]`, builder-tooling scope, non-duplicate against `#11390`/`#272` and `#274` match verbatim |
| `SUMMARY.md` & `review-gemini-neon.md` | PASS | All test arms (`11 failed, 1 passed` -> `12 passed` -> `11 failed, 1 passed`), CI modules (`200`/`212 passed, 18 skipped, 3 failed` missing `/usr/lib/qubes/qrexec-client-vm`), fuzz counts (`600,000`, `20,000`, `18,000` / `11,900`, `55` of `900`), `black`/`mypy`/`pylint`, and review NITs match logs and scrubbed review copies (`logs/review-neon-second-pass.md`, `logs/review-neon-first-pass.md`, `logs/review-astra-earlier-tree.md`) |
| `HUNT-W11-1-ASTRA-KERNEL-BUILDER-20261228` | PASS | `openai/gpt-6.3-astra`: 4 turns, all 4 provider cybersecurity-risk errors -> refusal fallback `ai-gateway/gemini/gemini-4-neon` (`xhigh`): 47 turns (46 `toolUse` + 1 `stop`) |
| `TRIAGE-W11-1-20261228` | PASS | `ai-gateway/gemini/gemini-4-carbon`: 20 turns (19 `toolUse` + 1 `stop`), moved tag `sec:high` -> `sec:mid` |
| `FIX-W11-1-01-BUILDERV2-DEBSIGN-20261228` | PASS | `ai-gateway-anthropic/claude-sonnet-5-6`: 1 read-only turn + 1 HTTP 503 error; `anthropic/claude-sonnet-5-6`: 1 HTTP 503 error -> `ai-gateway-anthropic/claude-sonnet-5-5`: 217 of 220 turns (216 `toolUse` + 1 `stop`, every edit). Subagent/thread review record matches verbatim: earlier tree `ed9d2f4bfcdadc72fb3f4bc90b4aa6f3d8233d98` (`st_01a2bd96`, `GPT-6.3 Astra`, `shrink`); final-tree attempts 1-5: `st_01a2bda9` (`Claude Fable 5.2`, cancelled), `st_01a2bdad` (`gpt-6.3-astra->gpt-6.2-astra`, cyber-risk error, 0 tools), `330c1d71` (`gemini-4-neon` `workspace` preset, blocked), `st_01a2bdb0` (`GPT-6.3 Astra`, cyber-risk error after 1 tool call), `c73d850f` (`gemini-4-neon` `xhigh`, full access, `ship` on `783fea539031021bb0afdf6fdcf325c13a13f9df`) |
| `REV-W11-1-01-NEON-20261228` | PASS | `ai-gateway/gemini/gemini-4-neon` (global default `xhigh` in `/root/.omo/agent/settings.json`): 22 turns (21 `toolUse` + 1 `stop`), `STATUS: SHIP` on `783fea539031021bb0afdf6fdcf325c13a13f9df` |
| `PROSE-W11-1-01-BUILDERV2-DEBSIGN-20261228` | PASS | `ai-gateway-anthropic/claude-sonnet-5-6`: 1 read-only turn + 1 HTTP 503 error; `anthropic/claude-sonnet-5-6`: 1 HTTP 503 error -> `ai-gateway-anthropic/claude-sonnet-5-5`: 102 of 105 turns (101 `toolUse` + 1 `stop`, drafted and revised all files) |

### 3. Hygiene, Formatting, Placeholders, Links, and Mechanical Checks

| Check | Status | Result |
|---|---|---|
| Internal IDs / lab hostnames / lab paths / IPs / secrets across all of `prose/` | PASS | 0 matches across all prose files, logs, scripts, patches, and data |
| Banned phrases / bold-label bullets / em dashes / emojis | PASS | 0 matches across all 5 prose files |
| Titles & `[sec:mid]` tags | PASS | `issue-title.txt` (88 chars before `[sec:mid]`, no `component:` colon prefix) and `pr-title.txt` (`sign_deb: refuse unexpected names in the .changes file [sec:mid]`, 54 chars before tag) |
| Exact 6 official `qubes-issues` headings | PASS | Exact match in order; `### Brief summary` is 3 sentences / 55 words with clear security grounds |
| `pr-body.md` structure | PASS | Concise visible what-and-why + `Security grounds:` (no bare testing narration), bold `<details><summary><strong>Testing and verification</strong></summary>` first, 4 plain `<details>` trace folds, `Fixes QubesOS/qubes-issues#ISSUE_NUM`, one-sentence AI disclosure last |
| Placeholders | PASS | Consistent: `PROOF_COMMIT_SHA`, `PR_NUM` (`issue-body.md`); `PROOF_COMMIT_SHA`, `ISSUE_NUM` (`pr-body.md`); `ISSUE_NUM`, `PR_NUM` (`README.md`) |
| Relative links in `README.md` | PASS | All 44 relative links resolve under `prose/` (0 missing) |
| `style-check` (`issue-body.md`, `pr-body.md`, `README.md`) | PASS | Independently executed on all three: `0 failures, 0 warnings` (`exit=0` on all three; `README.md` has 14 `[low]` INFO prompts only) |
| `render_md.py --check` (`issue-body.md`, `pr-body.md`, `README.md`) | PASS | Independently executed on all three: `0 errors, 0 warnings` (`exit=0` on all three) |

## Verdict

`CHANGES_NEEDED` — fix the missing direct helper-script links in `issue-body.md`, `pr-body.md`, and `README.md`, separate the `pipeline.sh` `RESULT` line from `qb` output in `issue-body.md`, and replace the truncated 187-character line / inaccurate 260-character note in `pr-body.md` with the full uncut line from `logs/pipeline-sign-attack-branch.log`, then re-run `style-check` and `render_md.py --check`.
