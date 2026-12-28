# Independent Cross-Family Prose Review - W12-1-01 (`QubesOS/qubes-builderv2-github` `[sec:mid]`)

- Verdict: `CHANGES_NEEDED`
- Reviewer: Gemini 4 Neon (`REV-PROSE-W12-1-01-NEON-20261228`, read-only cross-family review; zero edits to reviewed drafts, logs, scripts, repo, or tooling; no child subagents spawned; nothing pushed or posted)
- Writer reviewed: Claude Sonnet 5.6 (1 opening turn, then HTTP 503 `all_keys_exhausted` on both routes) -> Claude Sonnet 5.5 (77 turns, wrote all artifacts) in `PROSE-W12-1-01-UPDATES-STATUS-AUTHOR-20261228`
- Date: 2026-12-28
- Reviewed files under `/work/prose/`:
  - `issue-title.txt` (86 B, SHA-256 `eed21e5fed5de9ceeb8077a669e5ceff7dfe6619baa50dc5f6e35ff650e1247d`)
  - `issue-body.md` (8,820 B, SHA-256 `38d600b73940fa518bb18f95d41e8cb206696f1dda1af2239d096bce77e2a512`)
  - `pr-title.txt` (64 B, SHA-256 `e22ab1e5aa49b1a2f06cfb276e6aff7dbd6623ceebedbaa4ccf39dbf64f4d9f3`)
  - `pr-body.md` (8,012 B, SHA-256 `3b50c29ade301873feab30d26fb2c5265c02c922a91b8b9ea0ee4954f678c703`)
  - `README.md` (15,480 B, SHA-256 `12e601df9b8025681d42d851f3fa0b3aa0444decd37490ceb90efa956a45e41e`)

## Summary

The draft is strong on core technical accuracy, hygiene, and mechanical checks: all commit and tree SHAs, all 3 inline Python snippets, all 11 GitHub/GitLab permalinks, all live public-API counts (`853`/`84`/`63` and `30` open issues), all quoted log excerpts, all 30 relative links in `README.md`, zero internal/host leaks across all prose and staged logs/scripts, `style-check` (`0 failures, 0 warnings` on all 3 Markdown files), and `render_md.py --check` (`0 errors, 0 warnings` on all 3 Markdown files) pass cleanly.

Three concrete blocking issues require a short Round-2 prose revision before publishing or opening the upstream issue and PR:

1. **Stale/missing prose-review provenance in `README.md:L126` (`None when this page was written.`) and missing text-reviewer credit in `pr-body.md:L122` / `issue-body.md:L131`.**
2. **Helper scripts referenced without direct links in `issue-body.md:L40` and `pr-body.md:L15, L48, L72, L92, L100`.**
3. **Three factual overstatements or omissions in test scope and reproduction steps (`issue-body.md:L11, L127`, `pr-body.md:L17, L19`, `README.md:L90`).**

Two minor non-blocking precision items are also listed below and can be folded into the same revision.

---

## Blocking Fixes Required (`CHANGES_NEEDED`)

### 1. Update prose-review provenance in `README.md`, `pr-body.md`, and `issue-body.md`

- **Observed text:**
  - `README.md:L126`: `| Review of the text | None when this page was written. |`
  - `pr-body.md:L122`: `Written with AI assistance: Claude Sonnet 5.5 wrote the code and text, GPT 6.3 Astra and Gemini 4 Neon reviewed the code, an AI session ran the checks, no check by hand.`
  - `issue-body.md:L131`: `Written with AI assistance: Gemini 4 Carbon found the bug, Gemini 4 Neon triaged it, Claude Sonnet 5.5 wrote the text, an AI session ran the checks, no check by hand.`
- **Why this blocks:** Publishing these files verbatim after this review would leave `README.md` falsely claiming no text review happened and leave `pr-body.md` omitting the model that reviewed the text, violating the standing full per-step disclosure rule (`AGENTS.md`; `qubes-description-quality` D2.1 / D6 #12: PR trailer must name the models that wrote the code and text and those that reviewed them, matching the proof page's per-step table).
- **Required fix:**
  - In `README.md:L126`, record the independent cross-family prose review by `Gemini 4 Neon` (without internal lane IDs).
  - In `README.md:L125` (and `L130` if a different model runs Round 2), record the actual Round-2 writer model alongside Round 1 (`Claude Sonnet 5.6` opening turn + two HTTP 503 errors, `Claude Sonnet 5.5` Round 1, plus the Round-2 model).
  - In `pr-body.md:L122`, name `Gemini 4 Neon` as reviewer of the text as well as the code (e.g., `... GPT 6.3 Astra reviewed the code, Gemini 4 Neon reviewed the code and text, ...`), and reflect the Round-2 text writer if different from Sonnet 5.5.
  - In `issue-body.md:L131`, include `Gemini 4 Neon` as reviewer of the text (and the Round-2 writer if different).

### 2. Directly link helper scripts unknown to upstream reviewers (`issue-body.md:L40`, `pr-body.md:L15, L48, L72, L92, L100`)

- **Observed text:**
  - `issue-body.md:L40`: `The proof page has a script that prints what each tool does with an issue of another account, and this is its output on the base commit.` (no direct link to the script; proof folder URL appears 89 lines lower at `L129`).
  - `pr-body.md:L15`: `A script runs three stubbed cases.` (no direct link).
  - `pr-body.md:L48`, `L72`, `L92`, `L100` (inside trace folds): `$ python3 scripts/author_demo.py <checkout> <qubes-builderv2 checkout>` and `$ python3 scripts/compare_real_data.py <checkout> data/updates-status-last-1000-issues.json` / `data/updates-status-open-issues.json`. Neither script exists in `QubesOS/qubes-builderv2-github`, and neither is directly linked anywhere in `pr-body.md`.
- **Why this blocks:** Standing upstream-writing rule (`AGENTS.md`, 24 Dec 2026): *"Never reference helper scripts unknown to reviewers without direct links."*
- **Required fix:**
  - In `issue-body.md:L40`, link directly to `scripts/author_demo.py` at `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/PROOF_COMMIT_SHA/proofs/QubesOS__qubes-builderv2-github__updates-status-author-20261228/scripts/author_demo.py`.
  - In `pr-body.md`, directly link `scripts/author_demo.py` and `scripts/compare_real_data.py` (under `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/PROOF_COMMIT_SHA/proofs/QubesOS__qubes-builderv2-github__updates-status-author-20261228/scripts/...`) inside the `Testing and verification` fold (and/or in the one-line note introducing those trace blocks) so a maintainer reading `$ python3 scripts/author_demo.py` or `scripts/compare_real_data.py` can click straight to each script.

### 3. Fix three factual inaccuracies / omissions in test scope and reproducer prerequisites

1. **Missing Python prerequisites in `issue-body.md:L11` (`### Steps to reproduce`):**
   - Current text: `Use a Linux system with git, pytest, PyGithub and PyYAML installed. No token is needed. One test clones qubes-builderv2 from GitLab.`
   - Verified directly against `tests/conftest.py:225` and `/work/repos/qubes-builderv2`: `test_notify_060_adopt_only_issues_of_builders` uses the `workdir` fixture, which loads `qubesbuilder.config`. That unconditionally imports `pathspec` (`qubesbuilder/component.py:32`), `packaging` (`qubesbuilder/component.py:36`), and `dateutil` (`qubesbuilder/plugins/__init__.py:24,26`). On a host with only `git, pytest, PyGithub and PyYAML`, step 3 fails with `ModuleNotFoundError` (`.gitlab-ci.yml:66` explicitly installs `python3-pathspec`).
   - Required fix: Add `pathspec`, `packaging`, and `python-dateutil` to the prerequisites sentence in `issue-body.md:L11`.

2. **Omitted `tests/test_command.py` and overbroad probe claim in `pr-body.md:L19` and `README.md:L90`:**
   - Current text (`pr-body.md:L19`): `Not run: the integration tests of test_notify.py, test_command_report.py, test_action.py, test_action_bis.py and test_rpc.py. They need a GitHub token, sequoia and a Qubes executor, and they fail the same way on both trees.`
   - Current text (`README.md:L90`): `The other test files need a token for fepitre2-bot, sequoia and a Qubes executor. They fail or error the same way on both trees ([log](logs/other-tests-probe.log)).`
   - Verified directly against `repo/tests/`, `.gitlab-ci.yml:122-125`, and `prose/logs/other-tests-probe.log`:
     - `tests/test_command.py` (CI job `test-command`, which also requires `psutil` + sequoia) is missing from `pr-body.md:L19`.
     - `prose/logs/other-tests-probe.log` only probed four targets (`test_action_bis.py -k test_action_`, `test_command_report.py`, `test_rpc.py -k _parse_`, `test_action.py -k test_action_component`), not `test_command.py` and not the live-token cases of `test_notify.py`.
   - Required fix: Add `test_command.py` to the `Not run` list in `pr-body.md:L19`, and state accurately in both `pr-body.md:L19` and `README.md:L90` that the four probed suites in `logs/other-tests-probe.log` error the same way on both trees while `test_command.py` and the live-token cases of `test_notify.py` were not run.

3. **Overbroad "old and the new tools" wording for the 1,000-issue replay (`issue-body.md:L127`, `pr-body.md:L17`):**
   - `scripts/compare_real_data.py` runs only `updates-upload-repo` and `cleanup-updates-status` on the 30-issue and 1,000-issue snapshots (not `notify_issues.py`, which was tested separately by `real_pygithub_check.py` against the 30 open issues).
   - `issue-body.md:L127` says `On those 1,000 issues the old and the new tools print the same lines and act the same way` immediately after discussing all three tools including the notifier; `pr-body.md:L17` similarly says `the old and the new tools`.
   - Required fix: Specify `the old and the new upload and cleanup tools` in `issue-body.md:L127` and `pr-body.md:L17` (matching `README.md:L76`).

---

## Non-Blocking Polish Suggestions

1. **`--days` age-check precision (`issue-body.md:L121`, `pr-body.md:L3`, `README.md:L11`):**
   - `utils/updates-upload-repo:234-238` checks `if days < args.days and args.repo_name in ("current", "templates-itl", "templates-community"):`. Thus the threshold is **at least** `--days` old (`days >= args.days`), and it applies to `current`, `templates-itl`, and `templates-community` (not `security-testing`). Clarifying `at least --days (5 by default) for current and template repositories` is more exact.
2. **Supersession wording in `README.md:L109`:**
   - Sentence 1 (`a newer builder issue supersedes an older one for the same component and release whatever their labels`) is strictly true only for component issues (`-cur-test` stripped), not template issues (`-testing` retained), even though sentence 2 clarifies `For component issues...`. Changing sentence 1 to `a newer builder component issue` removes the tension.

---

## Verified Items (PASS)

### 1. Git SHAs, Diffstats, Patch Parity, and Permalinks - PASS

- Base commit: `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d` (`2026-12-22 21:33:53 +0100` / `2026-12-22T20:33:53Z`, still tip of `main` on 2026-12-28 per `logs/public-api-checks.log`).
- Commit 1: `c7d9dce4756ddf3b29b8a4eca6a6228ad32712a1` (`Act only on updates-status issues created by builders`, 3 files, `+56/-12`, tree `298afb525d8ec7f949d12194bc2c306fe31390ea`).
- Commit 2: `32cdb3bc2659b4978b1a313fe458dbaaea35c5a7` (`tests: check the author of updates-status issues`, 4 files, `+180/-1`, tree `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`).
- Exact reviewed `HEAD^{tree}`: `9f740a330bc65a6ee265c5ce6de111bc4a056fb1`.
- Exported patches in `prose/patches/` are byte-identical to `patches/0001-*.patch` and `patches/0002-*.patch`.
- All 3 inline Python snippets in `issue-body.md` match `git show 6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d:<path>` byte-for-byte:
  - `utils/updates-upload-repo#L144-L151`
  - `githubbuilder/notify_issues.py#L302-L309`
  - `utils/cleanup-updates-status#L156-L173`
- All 7 additional `QubesOS/qubes-builderv2-github` commit-SHA permalinks (`utils/updates-upload-repo#L6-L36`, `#L87-L94`, `#L194-L197`, `#L231-L233`, `#L245-L247`; `githubbuilder/notify_issues.py#L398-L404`; `githubbuilder/action.py#L836-L841`) match the cited source lines exactly.
- GitLab permalink `https://gitlab.com/QubesOS/qubes-builderv2/-/blob/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03/qubesbuilder/plugins/publish_rpm/__init__.py#L407-L419` verified against local `qubes-builderv2` commit `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03` (exact `min_age_days` check).
- Repository claims (`repo/README.md:85-90` comment-location policy, `repo/README.md:138-140` `Build-template` 1-hour age limit, `githubbuilder/command_report.py:82` `CommandReport._find_issue`, `utils/cleanup-updates-status:151-163` `-cur-test` stripping) all match source.

### 2. Live Public API Snapshots, Verbatim Trace Quotes, and Scrubbed Logs - PASS

- `prose/data/updates-status-last-1000-issues.json` (byte-identical to `all-issues-snapshot.json`): 1,000 issues, `#6126..#7125`, `2025-10-23T14:46:13Z` to `2026-12-26T05:37:45Z`; `qubesos-bot` 853, `qubesos-secondary-bot` 84, `fepitre-bot` 63; 971 closed, 29 open.
- `prose/data/updates-status-open-issues.json` (byte-identical to `open-issues-snapshot.json`): 30 open issues; `qubesos-bot` 25, `qubesos-secondary-bot` 2, `fepitre-bot` 2, `marmarek` 1 (`#566`, `"Place for build template commands"`, 2018-07-03, empty body).
- Issues `#7118` (`qubesos-secondary-bot`), `#7119` (`qubesos-bot`), `#7120` (`qubesos-secondary-bot`) verified titled `"app-thunderbird v3.0.0 (r4.3)"`.
- `logs/public-api-checks.log` confirms `author_association=NONE` for `qubesos-bot` (`#7125`) and `qubesos-secondary-bot` (`#7120`), `COLLABORATOR` for `fepitre-bot` (`#7047`), `MEMBER` for `marmarek` (`#566`).
- Every quoted line and timing in `issue-body.md` and `pr-body.md` matches the staged logs under `prose/logs/` verbatim.
- Diff between `review-gemini-neon.md` and `prose/logs/review-neon.md` is exactly `-8 / +8` lines (scrubbing `W12-1-01` and local paths only), matching `README.md:L95`. All 14 other copied logs match `evidence/` byte-for-byte.

### 3. Transcript Model Provenance Verification (Pre-Review Steps) - PASS

Independently parsed `message_end` entries across all five `out.jsonl` transcripts:

| Lane | Verified `out.jsonl` models & counts | Matches `README.md` |
|---|---|---|
| `HUNT-W12-1-GPGSIGN-BUILDERGH-SALT-20261228` | `ai-gateway/gemini/gemini-4-carbon`: 22 replies (`21 toolUse + 1 stop`), 0 fallbacks | Exact (`L120`) |
| `TRIAGE-W12-1-NEON-20261228` | `ai-gateway/gemini/gemini-4-neon`: 18 replies (`17 toolUse + 1 stop`), 0 fallbacks | Exact (`L121`) |
| `FIX-W12-1-01-UPDATES-STATUS-AUTHOR-20261228` | `ai-gateway-anthropic/claude-sonnet-5-6`: 1 opening reply (`todo`, `eval`, `read`), then 2 HTTP 503 errors (`ai-gateway-anthropic`, `anthropic`, `all_keys_exhausted`); `ai-gateway-anthropic/claude-sonnet-5-5`: 88 replies (`toolUse`); subagent `st_01a2bdc6` on `openai/gpt-6.3-astra` / `chatgpt-subscription/gpt-6.3-astra` (2 rounds: `shrink`, `ship`) | Exact (`L122-L123`) |
| `REV-W12-1-01-NEON-20261228` | `ai-gateway/gemini/gemini-4-neon`: 16 replies (`toolUse`), 0 fallbacks, `SHIP` | Exact (`L123`) |
| `PROSE-W12-1-01-UPDATES-STATUS-AUTHOR-20261228` | `ai-gateway-anthropic/claude-sonnet-5-6`: 1 opening reply (`todo`, 3 `read`, `eval`), then 2 HTTP 503 errors (`ai-gateway-anthropic`, `anthropic`, `all_keys_exhausted`); `ai-gateway-anthropic/claude-sonnet-5-5`: 77 replies (`76 toolUse + 1 stop`) | Exact (`L125`); `L126` needs update for this review (Blocker 1) |

### 4. Hygiene, Structure, Placeholders, Links, and Honest Scope - PASS

- Zero internal IDs (`W12-1-01`, `TRIAGE-ADD-01`, lane IDs, task IDs), zero lab hostnames (`build-host`, `test-host`, etc.), zero local paths, zero IP/AWS IDs across all 5 prose files and all staged files in `prose/logs/` and `prose/scripts/`.
- Zero banned phrases, zero em/en dashes, zero bold-headed bullet lists, zero emojis.
- `issue-body.md` uses the exact 6 official `QubesOS/qubes-issues` headings; `### Brief summary` is 57 words across 3 short sentences with explicit security grounds; honest `C: builder` / mocked-test scope (no fake issues posted to live `QubesOS/updates-status`).
- `pr-body.md` has 0 headings, concise visible what/why + security grounds + single merge-decision caveat (`GET /user`), followed immediately by `<details><summary><strong>Testing and verification</strong></summary>` (blank line after `</summary>`), 4 plain-summary decisive-trace folds, `Fixes QubesOS/qubes-issues#ISSUE_NUM`, and disclosure trailer.
- Consistent placeholders (`PROOF_COMMIT_SHA`, `ISSUE_NUM`, `PR_NUM`), zero stray `TODO`/`TBD`/`FIXME`.
- All 30 relative links in `README.md` resolve to existing non-empty files under `prose/`.

### 5. Independent `style-check` and `render_md.py --check` Runs - PASS

Tooling verified unmodified (`/root/.omo/agent/skills/qubes-description-quality/tools/style_check.py`, 37,100 B; `/srv/lanes/tools/render_md.py`, 34,685 B).

- `style-check`:
  - `issue-body.md` (`--kind issue --repo QubesOS/qubes-issues --title "Builder tools act on updates-status issues without checking who opened them [sec:mid]"`): `rc=0`, `result: 0 failures, 0 warnings` (796 visible words; `[low]` INFO items only).
  - `pr-body.md` (`--kind pr-body --repo QubesOS/qubes-builderv2-github --title "Act only on updates-status issues created by builders [sec:mid]"`): `rc=0`, `result: 0 failures, 0 warnings` (329 visible words; 3 `[low]` INFO items only).
  - `README.md` (`--kind issue --repo QubesOS/qubes-builderv2-github`): `rc=0`, `result: 0 failures, 0 warnings` (2,129 visible words; `[low]` INFO items only).
- `python3 /srv/lanes/tools/render_md.py --check`:
  - `issue-body.md`: `rc=0`, `0 errors, 0 warnings`
  - `pr-body.md`: `rc=0`, `0 errors, 0 warnings`
  - `README.md`: `rc=0`, `0 errors, 0 warnings`

Re-run both `style-check` (`0 failures, 0 warnings`) and `render_md.py --check` (`0 errors, 0 warnings`) on all three Markdown files after applying the Round-2 fixes.

## Final Verdict

`CHANGES_NEEDED`
