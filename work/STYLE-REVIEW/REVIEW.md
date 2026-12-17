VERDICT: install with the fixes below

Independent review of `/srv/qubes-lab/runs/completion-20261212/STYLE-SYNTH/` (`skills/qubes-code-quality/`, `skills/qubes-description-quality/`, `tools/style_check.py`, `WIRING.md`, `CHANGES.md`).

The underlying empirical work across the 162 per-repository guides, 14 family guides, and 7 description reference documents is solid: 73 of 73 cited PR comments and quotes verified against `STYLE-DATA-20261214/prs/`, 123 of 123 cloned repositories matched their `.gitlab-ci.yml` lint headers, and the linguistic calibration accurately identifies the real differences between maintainer prose and ours. However, installing `STYLE-SYNTH` unchanged would introduce hard-FAIL false positives on normal Qubes traces and valid PRs, wrongly treat active non-packaged repositories as retired, silently disable spaCy linguistic checks in normal invocations, fail to back up the new skill subdirectories in `ops_sync.py`, and leave two required writing surfaces (tracker advisories/proof READMEs and Matrix status-room notes) unwired.

All verified fixes under `STYLE-SYNTH/skills` (including `STYLE-SYNTH/tools`, which is a symlink to `skills/qubes-description-quality/tools`) are packaged in `fixes.patch` and verified with `patch -p1 --dry-run` plus full test runs (56 passed, 1 skipped without spaCy; 57 passed + 175 detector tests passed with spaCy 3.8). Remaining edits outside `skills/` (`WIRING.md`, `ops_sync.py`, `build/gen_guides.py`, `clear-human-communication`, `qubes-maintainer-review`) are listed below with exact changes.

## High-severity findings

### H1. `style_check.py` hard-FAILs on normal Qubes VM paths, disposables, package versions, and CRLF code blocks (fixed in `fixes.patch`)
- **False positive on `/home/user/` (`style_check.py:53`):** `INTERNAL` bans `/home/user/`, which is the default home directory in every Qubes AppVM. On our own PR `QubesOS/qubes-core-admin-client#545`, this fired **13 false-positive FAILs** on routine test lines such as `qvm-run -p $q 'sha256sum /home/user/marker'`. Narrowed in `fixes.patch` to specific workstation secret/tool paths (`/home/user/(?:aws2?|ghub|matrix-org-tok|vultr|ovh\d|perf2/|sec/|AGENTS\.md|\.omo/|\.config/opencode/)`).
- **False positive on `disp\d{3,5}` (`style_check.py:50`):** `INTERNAL` bans every `dispNNN`..`dispNNNNN` name, which matches every unnamed Qubes disposable (`disp1234`, `disp9042`) printed by `qvm-ls` or `qvm-run --dispvm` in folded traces. Narrowed in `fixes.patch` to our actual workstation name (`<local-dispvm>`).
- **False positive on `KSM` in performance/memory PRs (`style_check.py:58,195-198`):** `TIMING_ONLY` checks `KSM` per single sentence/line across the whole file including folds. On our `[perf:low]` PR `QubesOS/qubes-core-admin#1007` — where reporting KSM state is mandatory under `AGENTS.md` section 1 — this fired **3 hard FAILs** (`Tested on a bare-metal Qubes OS 4.3.2 machine (Xeon E-2386G, Xen 4.19...`, `[14:23:52] KSM in dom0: run=0...`). Fixed in `fixes.patch` by recognizing document-level timing/memory/perf context (`[perf:*]` title tag or timing/memory keywords in visible prose) for `KSM`, while still failing `KSM` on ordinary bug/security PRs (verified: `#1007` drops from 3 to 0 KSM FAILs; `#254` still fails on KSM).
- **CRLF breaks fenced code stripping (`style_check.py:45,417`):** `read_text()` did not normalize `\r\n`, and `FENCE_RE` (`^\1[ \t]*$`) fails to match ```` ```\r ````. On any GitHub-API or Windows CRLF body containing a ```` ```sh ```` block with `# comment`, `prose_only()` leaves the fence intact and `check_markup()` hard-FAILs with `FAIL headings`. Fixed in `fixes.patch` by normalizing `\r\n` and `\r` to `\n` in `read_text()`.
- **False positive on package names in `MODEL_RE` (`style_check.py:36,177-182`):** `check_model_names()` scanned raw lines inside `<details>` folds, fenced code blocks, and quotes, and matched `opus-1.5.1` (standard Fedora audio package) and `gpt2` (partition label). Fixed in `fixes.patch` by masking folds/fences/blockquotes before scanning for stray model names and tightening model version digits (`gpt[- ]?[3456]`, `(?:opus|sonnet|haiku|fable)[- ]?[3456]`).
- **False positive on 4-part software versions in `public_ipv4` (`style_check.py:60,185-192`):** `Xen <version>` or `kernel <version>` hard-FAILs as `public IP address` because `VERSION_CONTEXT` only looked 12 characters back for `version|release|rpm|...`. Expanded lookbehind to 24 characters and added common software/distro names (`xen|linux|kernel|qubes|fedora|debian|...`) in `fixes.patch`.

### H2. `qubes-code-quality` C0.6 wrongly declares all repositories without `.qubesbuilder` retired (fixed in `fixes.patch`)
- `skills/qubes-code-quality/SKILL.md` C0.6 states: `retired or frozen repositories (builder v1, R4.1-only packaging, repositories without .qubesbuilder) get no PRs`.
- Verified against `/srv/qubes-lab/repos/` on `aws`: active, non-packaged repositories have no `.qubesbuilder` by design, including `qubes-builderv2` (last commit 2026-12-01), `qubes-builderv2-github` (2026-11-06), `qubes-builder-rpm/debian/archlinux` (2026-11-19), `qubes-release-configs` (2026-11-19), `qubes-template-whonix/kicksecure` (2026-05), `qubes-whonix` (2026-10-11), `qubes-mirage-firewall` (2026-10-31), `qubes-secpack` (2026-12-07), `qubes-doc`, `qubes-posts`, `qubesos.github.io`, `openqa-tests-qubesos`, `qubes-continuous-integration`, and `qubes-pecheck`. The rule over-generalized `STYLE-PACKAGING-SYSTEM` 3.1 (which referred only to retired *packaging* repos like `qubes-dnf`). Fixed in `fixes.patch` to scope the criterion to packaging repositories without `.qubesbuilder` or with `.qubesbuilder` set to `{}`.

### H3. `WIRING.md` section 0 claims `ops_sync.py` backs up the new skill trees, but `ops_sync.py` does NOT copy subdirectories
- `WIRING.md` section 0 item 1 says: `` `ops_sync.py` already syncs the skill directories to the tracker's `ops/`, so the checker, its data and its tests travel with them; check that the sync copies subdirectories (`references/repos/`, `references/families/`, `tools/detectors/`). ``
- Verified against `/srv/qubes-lab/tracker/ops/tools/ops_sync.py` lines 27-88: `ops_sync.py` uses a hardcoded flat `FILES` dict mapping only 5 exact files for these two skills (`qubes-code-quality/SKILL.md`, `qubes-code-quality/references/repos.md`, `qubes-description-quality/SKILL.md`, `references/examples.md`, `references/templates.md`) and copies them into `skills/` (not `ops/`). Installing the refined skills without updating `ops_sync.py` to recursively copy `qubes-code-quality/` and `qubes-description-quality/` (excluding `__pycache__` and `.pytest_cache`) leaves all 162 repo guides, 14 family guides, 5 new description references, and `tools/` out of git/Radicle backups, breaking `AGENTS.md` section 5 ("Resumable from zero").

### H4. `WIRING.md` completely omits two of the seven writing surfaces (tracker advisories/proof READMEs, Matrix status-room notes) and barely wires mailing-list mail
- Required coverage check across all 7 writing surfaces:
  1. Patches and commit messages: covered (`AGENTS.md`, `REMOTE-LANE-HEADER.md`, `JUDGE-QUEUE/README.md`, `ISSUE-FIX-RULES.md`, `KIT-RULES.md`, `REVIEW-RULES.md`).
  2. PRs: covered across `AGENTS.md`, rules, and judge brief.
  3. Issues: covered (`AGENTS.md`, `JUDGE-QUEUE/README.md`, `EXP-RULES.md`).
  4. Comments and review replies: covered (`JUDGE-QUEUE/README.md`, `REVIEW-RULES.md`), though `AGENTS.md` snippets in sections 1-2 only mention `--repo` and `--title` rather than `--kind comment|reply|mail`.
  5. Mailing-list mail: **partially missing** — only appears in `JUDGE-QUEUE/README.md` (`--kind pr-body|issue|comment|reply|mail`); omitted from `AGENTS.md` section 7, `BRIEF.md`, `EXP-RULES.md`, and `hsend.py`.
  6. **Tracker advisories and proof READMEs: completely missing** — `PROOF-RULES.md` only wires `style_check.py --kind pr-body`; neither `WIRING.md` nor `style_check.py` covers `advisories/*.md`, `proofs/*/README.md`, `WORKAROUNDS.md`, `publish_and_push.py`, or `gate_push.py`.
  7. **Status-room notes (Matrix `#qubes-audit-status:matrix.org`): completely missing** — neither `AGENTS.md` rule 7c nor `matrix_bot.py` is mentioned in `WIRING.md`, and `style_check.py` has no `--kind status-note` mode.
- `WIRING.md` **does** succeed in avoiding duplication of skill text. See the Wiring section below for the exact additions needed.

### H5. `style_check.py` misses uppercase `AWS`, bare `#N` issue refs in PR bodies, and wrong `qubes-issues` heading levels (fixed in `fixes.patch`)
- **Uppercase `AWS` missed (`style_check.py:50`):** `lab host name` regex lacked `re.I`. On `QubesOS/qubes-core-admin-linux#254`, three occurrences of `private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host)` passed without flagging `AWS`, and `nested Qubes OS 4.3.2 lab` bypassed `\bnested[- ]labs?\b`. Fixed in `fixes.patch` (all 3 `AWS` leaks and 4 `nested ... lab` leaks on `#254` are now caught).
- **Bare `#N` issue refs missed in PR bodies (`style_check.py:271-283`):** `check_commit()` catches `Fixes #N`, but `check_prose()` never checked PR bodies. On `QubesOS/qubes-core-admin-client#545`, `related to #3498` (pointing to the wrong repo instead of `QubesOS/qubes-issues#3498`) was missed. Fixed in `fixes.patch` (without false-positiving on markdown links like `Fixes [#9913](https://github.com/QubesOS/qubes-issues/issues/9913)`).
- **Wrong `qubes-issues` heading levels missed (`style_check.py:213`):** `check_markup()` matched `^#{1,6}\s+` and checked only heading names, so `## Qubes OS release` (level 2 instead of `###`) exited 0. Fixed in `fixes.patch` to require level-3 (`###`) headings on `QubesOS/qubes-issues`.

### H6. `style_check.py` `--kind shape`: `test-ratio` hard-FAIL blocks clean 1-5 line fixes with thorough tests, and `--pr` ignores PR issue comments (fixed in `fixes.patch`)
- **`test-ratio` (`style_check.py:378-383`, `qubes-code-quality` C4.3):** Hard-failing whenever `test > 60` and `ratio > 3.0` blocks a clean 2-line bug fix with 64 lines of distinct unit tests (verified locally: `FAIL test-ratio: 64 test code lines for 1 non-test lines`), and `CHANGES.md` itself notes it failed 2 of 15 real merged maintainer PRs. Because `--tests-requested` only applies after a maintainer asks, brand-new small fixes have no clean path unless tests are artificially truncated. Fixed in `fixes.patch`: `WARN` for 61-120 added test lines (requiring one sentence of justification), `FAIL` above 120 test lines unless `--tests-requested` (still catches `#999`'s 453 lines and passes the existing 200-line test in `test_style_check.py`).
- **`last_review_from_pr` ignores PR issue comments (`style_check.py:361-366`):** Only queries `/pulls/{num}/reviews`, ignoring `/issues/{num}/comments` where `marmarek`, `marmarta`, and `ben-grande` frequently post substantive reviews (e.g. `core-admin-client#412`, `#466`, `#499`, `desktop-linux-manager#338`, `manager#484`). Fixed in `fixes.patch` to check both `/pulls/{num}/reviews` and `/issues/{num}/comments` (skipping author, `[bot]`, `qubesos-bot`, `codecov`).

## Medium-severity findings

### M1. `style_check.py` `security-grounds` regex false-positives on valid security descriptions (fixed in `fixes.patch`)
- On `QubesOS/qubes-core-admin-linux#254`, paragraph 1 explicitly states all four grounds (`A compromised UpdateVM can get dom0 to take packages from repositories that the update doesn't use. qubes-receive-updates accepts whatever the UpdateVM sends ... in the runs below main accepts a devel-signed build`), yet `style_check.py` hard-FAILed with `missing: what they control, what was shown`.
- Similarly, a QSB-128 style lead (`A malicious qube running an X11 client can hide its colored window border in dom0 on a default install. Verified on Qubes OS 4.3.2.`) hard-FAILed `missing: what they control`.
- Broadened `what they control` and `what was shown` patterns in `fixes.patch` while keeping `test_sec_item_needs_all_four_grounds` strict when evidence is absent.

### M2. `WIRING.md` invokes system `python3` in sections 1-6 instead of section 0's `~/venv-style/bin/python`
- Section 0 item 2 installs spaCy into `~/venv-style`, but sections 1-6 invoke `~/.omo/agent/skills/.../style_check.py` (shebang `#!/usr/bin/env python3`) or `python3 ~/.omo/agent/skills/.../style_check.py`. On `aws2`, `/usr/bin/python3` has no `spacy`, so every lane and judge following sections 1-6 will silently skip all linguistic D0 detectors (`INFO linguistics: detectors skipped`). Either use `~/venv-style/bin/python` in sections 1-6 or install a wrapper/shebang pointing to `~/venv-style/bin/python`.

### M3. `[low]`-precision linguistic detectors emit `WARN`, creating mandatory busywork under `WIRING.md` (fixed in `fixes.patch`)
- `detectors/README.md` defines `[low]` flags (`S3 agentless_passive`, `W8 vague_quantifier`, `S2 heavy_subject`, `W3 light_verb`) as "constructions maintainers use as often as we do or more, where a flag is a prompt to re-read, not a likely fault."
- On 5 real merged human PRs (including Marta-praised `qubes-desktop-linux-manager#295` and Marek's `qubes-gui-daemon#177`), `style_check.py` emitted 1-8 `WARN`s per PR, dominated by `[low]` flags (`is set`, `is launched`, `be denied`, `multiple`). On our `#1029`, 18 of 23 `WARN`s were `[low]`, and `W3 light_verb` falsely suggested rewriting `has no such step` -> `step` and `made the broken backups` -> `backup`.
- Because `WIRING.md` mandates "every WARN gets one sentence in the lane/judge note", emitting `[low]` prompts as `WARN` forces 5-15 boilerplate justifications per PR. Fixed in `fixes.patch`: `[high]` linguistic detectors emit `WARN`, `[low]` prompts emit `INFO` (with `--all-linguistics` to promote `[low]` to `WARN`). On the 5 adapted human PRs this cuts `WARN` noise from 19 total warnings down to 4 real `[high]` items (0-2 per PR).

### M4. Internal contradictions in `SKILL.md` and per-repo guides (fixed in `fixes.patch`)
- **`C0.0` precedence vs standing user rules (`qubes-code-quality/SKILL.md`):** `C0.0` states `"Where the guide and a general rule below differ, the guide wins"` without carving out standing workspace/user rules. Meanwhile `qubes-core-agent-linux.md` section 8 explicitly told agents to avoid `folds`, contradicting the user's 14 Dec decision ("keep full traces folded"). Both fixed in `fixes.patch`.
- **`D2.1` vs `D2.5` and `D2.6` vs `check_trailer` (`qubes-description-quality/SKILL.md`):**
  - `D2.1` says `"For a one-commit PR the description is the commit message plus one verification sentence"`, while `D2.5` says `"Never in the visible text: ... a recap of the commit message"` and `D2.1 #1` bans code names in Sentence 1. Clarified in `fixes.patch`.
  - `D2.6` says `"Folds come after the visible text"`, which led to ambiguity with `check_trailer()` requiring `Models used:` and `Written with AI assistance.` as the literal last lines of the file (after `</details>`). Putting `<details>` after `Written with AI assistance.` triggers 2 hard FAILs. Clarified in `fixes.patch` (`D2.6` now specifies folds sit between visible prose and the final trailer lines, matching `test_style_check.py` `GOOD_PR` and existing PRs).
- **`W10` overfits maintainer pronouns (`qubes-description-quality/SKILL.md`):** Telling an external AI-assisted account to use `"we" for the project` copies maintainers' own voice ("We don't support PXE boot anyway"). Fixed in `fixes.patch`: use `I` for your own runs/views and name `Qubes OS` or the component rather than `we`.
- **Unflagged conflicts with sibling skills and `AGENTS.md`:**
  - `CHANGES.md` section 5 proposed edits to `qubes-maintainer-review`, but missed **`clear-human-communication` section 4** (which still bans naming models: `Never narrate internal AI loops or name models (Claude, Gemini, Fable, Opus, GPT)`), **section 1** (whose "Good" example starts with `On Qubes OS 4.3, ...`, directly flagged by `T1 framing_opener`), and **section 0** (still says Opus 5.5 rather than Fable 5.2).
  - `qubes-code-quality` `C1.3` (`role-played reviews ("act as @name") produce no requirements`) is in tension with `AGENTS.md` rule 7e (`a separate reviewer agent acts as that project's maintainer`); `CHANGES.md` section 4 did not flag this for reconciliation.
  - `qubes-description-quality` `D6 #8` / `D2.5` (banning `KSM` outside timing/memory claims) conflicts with `/srv/lanes/AGENTS.md` section 1 (`every proof states whether KSM was on where the test ran`); reconcile by clarifying in `AGENTS.md` that KSM state belongs in the tracker proof README (and in PRs/folds only for timing/memory/perf claims).

### M5. Verified factual inaccuracies in per-repository guides and `security-writing.md` (fixed in `fixes.patch`)
- **`qubes-mgmt-salt-dom0-qvm.md` (at cited commit `763d186277bb`):**
  - Claims `parse_device` is at `:1076-1087` (actually `:1102-1122`; lines 1076-1087 are `--detach` argument registration and `current_devices = []`).
  - Claims `SaltInvocationError` at `:71, 1084` (actually `:68, 1118`), `CommandExecutionError` at `:2415` (actually `:2416`), `save_status(retcode=1, ...)` at `:1132, 1715` (actually `:1167, 1727`), `__opts__['test']` at `:1710, 1817` (actually `:1720, 1832`), and `firewall.Rule` at `:1811-1814` (actually `:1825-1828`).
  - Claims `rpm_spec/qubes-mgmt-salt-dom0-qvm-dom0.spec.in:37-50` lists `tests/*`; actually lines 38-52 explicitly list `/srv/formulas/test/qvm-formula/qvm/tests-salt-call`, `init.sls`, and `init.top` (no glob).
- **`qubes-core-qubesdb.md` & `repos.md` (at cited commit `ec6e829`):** Header `Test` row tells agents to run `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz`, omitting `db-daemon_fuzzer`, even though section 3 (and `fuzz/Makefile:6`) explicitly notes the default `all` target builds `db-daemon_fuzzer_seed_corpus.zip` and requires `zip`.
- **`qubes-vmm-xen.md` (at cited commit `9b0525df4bcc`):** Claims `xen.spec.in:84-91` lists `1100+` reproducibility/other and `1200+` GVT-g; lines 84-91 actually end at `1100+: Others` (GVT-g `Patch1200`-`Patch1202` are at lines 170-172). Also extrapolates PR `#137` (`DemiMarie` wrote `"Nit: atoi() is recommended against."`, without naming `strtol`/`strtoul`).
- **`qubes-builder.md`, `qubes-ansible-collections.md`, and `repos.md`:** Header `Languages` rows mislabel `qubes-builder` as `Python` (it is a Make + Shell system per section 1) and `qubes-ansible-collections` as `Jinja` (it is 38 YAML/Ansible files + 2 Jinja2 templates per section 2).
- **`skills/qubes-description-quality/references/security-writing.md`:** Four unresolved reference-style links (`[2026-12-11 post][XP]`, `[QSB-118][Q118]`, `[QSB-128][Q128]`, `[QSB-129][Q129]`) because the `Sources:` paragraph at line 78 is inline prose rather than Markdown link definitions. Converted to inline links in `fixes.patch`.

## Low-severity findings

### L1. Systematic `build/gen_guides.py` `Sources` strip artifacts across 59+ per-repo guides
`CHANGES.md` states "lane data paths dropped from the Sources sections", but `gen_guides.py`'s `clean_sources()` regex missed unbackticked or differently named paths and left malformed punctuation across the 162 generated guides:
- 59 guides still retain relative lane data paths (`data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, `data/commit_norms_human.json`, `data/ci-local-runs.txt`, etc.) and 13 still retain `prs/<repo>.jsonl`.
- 36 guides have blanked-out empty labels (`PR dataset:  (200 PRs...)` in `qubes-vmm-xen.md`, `qubes-gui-daemon.md`, `qubes-gui-rust.md`, `qubes-core-agent-windows.md`).
- 31 guides have trailing `, .` (`qubes-mgmt-salt-dom0-qvm.md`, `qubes-core-agent-windows.md`, etc.).
- 13 desktop-family guides have the doubled phrase `the GitHub PR export the PR export (2026-12-14)`.
Fix in `build/gen_guides.py` and re-run normalization (not put in `fixes.patch` because regenerating 60+ generated guides is cleaner than hand-patching 60 files).

### L2. Stale disclosure/length wording in 16 per-repo / family guides and self-warnings in `examples.md`
- 16 per-repo and family guides (including `qubes-core-agent-windows.md`, `qubes-gui-agent-windows.md`, `qubes-windows-utils.md`, `qubes-vmm-xen-windows-pvdrivers.md`, `qvm-create-windows-qube.md`, `families/windows.md`, `families/gui.md`) tell agents to end PRs with `Written with AI assistance.` without mentioning the mandatory `Models used:` line, and `qubes-gui-agent-windows.md:58` still mentions a word cap (`under 150 words where possible`).
- Running `style_check.py` (with spaCy) on `STYLE-SYNTH`'s own rewritten model PRs in `examples.md` section 6 produces 4 `[high]` warnings on Example 1 (`core-admin#1009`: two semicolons, two 3+-identifier sentences) and 3 `[high]` warnings on Example 2 (`core-admin#1029`: two >35-word sentences, one semicolon). Polishing those two examples removes mixed signals.

### L3. Minor `style_check.py` and `repo_style.json` issues
- **Commit-body detector line numbers off by +2 (`style_check.py:338`):** `run_linguistics` received `body` (sliced from line 3) with no offset, so commit-body warnings reported line numbers 2 lines too low (e.g. `core-admin#915`: `wrap` reported line 8 while `W8` reported line 6 for the same line). Fixed in `fixes.patch`.
- **`repo_style.json` `common_prefixes` drift:** Built from PR commit subsets rather than full repo git logs, so `qubes-core-admin`'s `common_prefixes` is only `['tests', 'q-dev', 'ci', 'gui']` (omitting `storage`, `storage/reflink`, `api/admin`, `ext/block`, which `qubes-core-admin.md` section 5 lists as top prefixes), and `qubes-secpack` lists historical bulletin numbers (`QSB-108`, `QSB-086`, `Canary-25`). Only causes `WARN`, not `FAIL`, so low severity; worth refreshing from the per-repo git-log stats.
- **`qubes-doc.md` PR `#1609` attribution:** `"lets not oversell Qubes"` was written by non-member `crass`, not a maintainer (the AI-picture disclaimer on `#1609` was by maintainer `maiska`).
- **`qubesos.github.io.md` branch note:** Line 12 says `Read at main 43374c8` while section 4 says `published from master`; verified via GitHub API that `default_branch` is `main` and both `main` and `master` point to `43374c86df` (harmless, could note both).
- **`qubes-app-linux-gpg-sign.md` and `qubes-meta-packages.md`:** Header table rows contain `\|` inside backtick code spans (`printf data \| ...`, `systemd-run ... \|\| :`), which renders literally with backslashes in some GFM parsers.

---

## Verification Ledger

### 1. Accuracy Audit (45+ code/CI/packaging rules + 73 PR quotes across 20+ repos, plus 123-repo CI scan)

| Repository | What was verified against `/srv/qubes-lab/repos/` and `STYLE-DATA-20261214/` | Result |
|---|---|---|
| `qubes-core-admin` (`e4f81ba169bc`) | `.gitlab-ci.yml`, `.pylintrc:57,63,98`, `qubes/api/__init__.py:83-88,329-365`, `admin.py:105,1542`, commit count (500+93=593), PRs `#790`, `#859`, `#905`, `#907`, `#908`, `#985`, `#999` | All accurate |
| `qubes-core-admin-client` (`9bd168a0688e`) | `.gitlab-ci.yml`, `.pylintrc:93`, `pyproject.toml` ruff config, `dochelpers.py:153`, `doc/conf.py:359`, commit count (238+90=328), PRs `#387`, `#398`, `#412`, `#457`, `#466`, `#469`, `#473`, `#499` | All accurate |
| `qubes-core-agent-linux` (`573c5c0`) | `.gitlab-ci.yml`, `qubes-rpc/Makefile:14`, `qubes-sync-clock:28-55`, `vm-log.c:237`, PRs `#541`, `#613`, `#619`, `#625`, `#636`, `#646`, `#665`, `#671`, `#679` | Code/PR evidence accurate; Section 8 contradicts user fold rule (M4) |
| `qubes-core-admin-linux` (`f2120f6`) | `.gitlab-ci.yml`, `qube_connection.py:59-62,384`, `process_result.py:62,86`, `qubes-receive-updates:41`, `qfile-dom0-unpacker.c:115,144` | All accurate |
| `qubes-core-qrexec` (`af10573`) | `.gitlab-ci.yml`, `.pylintrc:12,261`, `qrexec-daemon.c:1338,1397,1432,1452-1486`, `qrexec.h:42,49`, `libqrexec-utils.h:372-383`, `utils.py:74-83`, commit count (136), PRs `#115`, `#154`, `#217`, `#223`, `#227`, `#232` | All accurate |
| `qubes-core-qubesdb` (`ec6e829`) | `.gitlab-ci.yml`, `include/qubesdb.h:93,94,123`, `db-cmds.c:38,80,96`, `fuzz/Makefile` | **Defect (M5):** header `Test` row omits `db-daemon_fuzzer` target |
| `qubes-linux-utils` | `.gitlab-ci.yml`, `Makefile`, `qrexec-lib/Makefile:2`, PR `#75` | All accurate |
| `qubes-gui-daemon` (`4d8c2519ec70`) | `.gitlab-ci.yml`, `Makefile`, `gui-daemon/Makefile`, `xside.c:88,97,1321,1332,3234-3263`, `debian/rules:32`, `guid.conf:4-6`, PRs `#82`, `#97`, `#149`, `#155`, `#180` | All accurate |
| `qubes-gui-rust` (`d5fa72c4`) | `.cargo/config:7-12`, `qubes-castable/Cargo.toml:5`, `qubes-gui/src/lib.rs:106-118`, `qubes-gui-connection/src/lib.rs:23-25`, `vchan/src/lib.rs:22`, PRs `#2`, `#4` | All accurate (Sources strip glitch L1) |
| `qubes-desktop-linux-manager` (`364dc8a94d3d`) | `.gitlab-ci.yml`, `mypy.ini`, `run-tests.sh`, `progress_page.py:264-275`, PRs `#234`, `#300`, `#338` | All accurate |
| `qubes-desktop-linux-menu` | `.gitlab-ci.yml` (`.lint` `-l80` + `mypy`) | Accurate |
| `qubes-manager` (`55a87fe7ae5d`) | `.gitlab-ci.yml` (unused `BLACK_ARGS`), `.pylintrc`, PRs `#447`, `#467`, `#470`, `#484` | Accurate (Sources double phrase L1) |
| `qubes-app-linux-split-gpg2` (`c72f19ce425e`) | `.gitlab-ci.yml`, `run-tests.sh`, `splitgpg2/__init__.py:114,181-184,956,976`, PRs `#11`, `#12`, `#13`, `#15`, `#29` | Accurate (`_hex_regex` is `:182`, not `:181`) |
| `qubes-mgmt-salt-dom0-qvm` (`763d186277bb`) | `.gitlab-ci.yml`, `.qubesbuilder`, `version`, `spec.in`, `ext_module_qvm.py`, commit count (23), PRs `#2`, `#7`, `#11`, `#39` | **Defects (M5):** 6 shifted line ranges in `ext_module_qvm.py` and wrong `tests/*` spec `%files` claim |
| `qubes-ansible-collections` | `.gitlab-ci.yml` (`.lint` overridden to `yamllint` + `ansible-lint`) | CI accurate; **Defect (M5):** `Languages` header says `Jinja` |
| `qubes-anaconda-addon` (`d19b7de1a14d`) | `.gitlab-ci.yml`, `.qubesbuilder`, `version`, `spec.in`, `utils.py:250-263`, commit count (8), PRs `#7`, `#23`, `#30` | All accurate |
| `qubes-builderv2` (`12fc331`) | `.gitlab-ci.yml:322-360`, `mypy.ini`, `common.py:62-80,111-147`, PRs `#136`, `#170`, `#196`, `#233`, `#263` | All accurate |
| `qubes-builder` | PRs `#189`, `#199`, section 1 vs header table | **Defect (M5):** `Languages` header says `Python` |
| `qubes-core-agent-windows` (`02d51a15f6`) | `.gitlab-ci.yml`, `.qubesbuilder` (exact 17/17/6/1/14 counts), `version`, commit count (16), PRs `#7`, `#13`, `#20`, `#21` | All accurate (missing `Models used:` note L2) |
| `qubes-vmm-xen` (`9b0525df4bcc`) | `.gitlab-ci.yml`, `.qubesbuilder`, `version`, `rel`, `xen.spec.in:65-95,170-172`, `PKGBUILD.in:1-40`, commit count (60+1=61), PRs `#127`, `#137`, `#172`, `#195`, `#196` | **Defects (M5):** `xen.spec.in:84-91` bands and `#137` extrapolation |
| `qubes-rpm-oxide` (`7d453a2`) | `openpgp-parser/src/lib.rs:7,22`, `signature.rs:172`, `rpm-crypto/src/lib.rs:7`, `rpm-parser/src/header/mod.rs:20` | All accurate |
| `qubes-secpack` (`808dbca`), `qubes-doc`, `qubesos.github.io` | `QSBs/qsb-template.txt`, PRs `secpack#66,#87`, `doc#1609,#1631,#1646,#1676,#1714,#1778`, `qubesos.github.io#273` + GitHub branches | Accurate (minor notes L3) |
| Automated scan (all 123 cloned repos) | `.gitlab-ci.yml` (`black`/`.lint`/`pylint`/`mypy`/`shellcheck`) vs guide `Lint` headers | 123/123 accurate (verified `qubes-ansible-collections` overrides `.lint` script) |

### 2. Checker Evaluation (`style_check.py`)

- **Unpatched test runs:**
  - System `python3` (no spaCy): `50 passed, 1 skipped`.
  - spaCy 3.8 venv (`/srv/lanes/STYLE-PROSE-LINGUISTICS/venv/bin/python`): `51 passed`; `detectors/tests`: `175 passed`.
- **5 real merged human PRs from `STYLE-DATA-20261214/prs/`** (`qubes-core-admin#915`, `qubes-core-admin-client#497`, `qubes-gui-daemon#177`, `qubes-desktop-linux-manager#295`, `qubes-builderv2#267`):
  - Raw human PRs failed **only** on our account's three mandatory markers (`models-line`, `disclosure`, `title` tag); all 5 first commit messages exited `0`.
  - Adapted with our tag + trailer: all 5 exited `0` (0 FAILs), with 1-8 `WARN`s before `fixes.patch` (mostly `[low]` `S3`/`W8` noise) and 0-2 `WARN`s after `fixes.patch`.
- **5+ of our real long posts listed in `/srv/qubes-lab/tracker/docs/submissions.md`** (full live bodies fetched read-only via GitHub API, since `STYLE-DATA-20261214` truncates bodies at 4,000 chars):
  - `QubesOS/qubes-core-admin#1029` (PR, sec, 830 vis words): unpatched 6 FAIL / 23 WARN -> caught missing `Models used:`, missing attacker in opening, `nested lab` + `KSM` leaks; patched 6 FAIL / 5 WARN.
  - `QubesOS/qubes-core-admin-linux#254` (PR, sec, 665 vis words): unpatched 7 FAIL / 18 WARN -> false-positive `security-grounds` FAIL, missed 3 uppercase `AWS` leaks and 4 `nested Qubes OS 4.3.2 lab` leaks; patched 9 FAIL / 8 WARN (clears `security-grounds` FP, catches all 3 `AWS` and 4 `nested ... lab` leaks).
  - `QubesOS/qubes-core-admin-client#545` (PR, bug, 589 vis words): unpatched 45 FAIL / 12 WARN -> **13 false-positive `/home/user/` FAILs**, 2 `KSM` FAILs, missed bare `related to #3498`; patched 31 FAIL / 7 WARN (clears all 13 `/home/user/` FPs, catches `related to #3498`, retains all 28 real `e2e-*` lab qube leaks).
  - `QubesOS/qubes-issues#11403` (issue, bug, 599 vis words): unpatched 1 FAIL / 13 WARN -> caught missing `Models used:` and `component:` prefix on issue title; patched 1 FAIL / 7 WARN.
  - `QubesOS/qubes-issues#11413` (issue, sec, 586 vis words): unpatched 6 FAIL / 16 WARN -> caught missing `Models used:`, 3 `e2e-u25v-*` lab qube leaks, `nested lab`, missing `what was shown` in opening; patched 7 FAIL / 4 WARN (also catches `nested 4.3.2 lab`).
  - `QubesOS/qubes-core-admin#1007` (PR, `[perf:low]`, 624 vis words): unpatched 14 FAIL -> **3 false-positive `KSM` FAILs on a perf PR**; patched 11 FAIL (0 KSM FPs, retains all 10 `e2e-px2-*` leaks + missing `Models used:`).

### 3. Required `WIRING.md` and External Tool Updates (not in `fixes.patch`)

1. **Fix `ops_sync.py` backup coverage (H3):** Update `WIRING.md` section 0 item 1 to instruct replacing the 5 flat skill entries in `ops_sync.py` with recursive directory sync for `qubes-code-quality/` and `qubes-description-quality/` into `skills/` (excluding `__pycache__` and `.pytest_cache`), and fix the wording `tracker's ops/` -> `tracker's skills/`.
2. **Fix spaCy Python invocation (M2):** Update `WIRING.md` sections 1-6 to invoke `~/venv-style/bin/python ~/.omo/agent/skills/qubes-description-quality/tools/style_check.py` (or install a small executable wrapper/shebang using `~/venv-style/bin/python`), and update `WIRING.md` sections 1, 3, 4, 6 so only `WARN` (`[high]` linguistic + structural warnings) require one-sentence answers while `[low]` `INFO` lines are re-read prompts.
3. **Wire the missing writing surfaces (H4):**
   - **Tracker advisories & proof READMEs:** Add wiring in `PROOF-RULES.md` and `AGENTS.md` section 4 (plus `publish_and_push.py` / `gate_push.py`) to follow `qubes-description-quality` D0 + `security-writing.md` for `advisories/*.md` and `proofs/*/README.md` (and consider adding `--kind advisory` / `--kind note` to `style_check.py` running internal-vocab, IP, denylist, placeholder, model-name, markup, and D0 checks without requiring GitHub PR trailers).
   - **Matrix status-room notes:** Add a bullet in `WIRING.md` for `AGENTS.md` rule 7c / `matrix_bot.py` pointing status notes to `qubes-description-quality` D0 (plain outside-reader terms, no internal shorthand or lane IDs; scrubbed by `matrix_bot.py`).
   - **Mailing-list mail:** Explicitly add `--kind mail` wiring in `AGENTS.md` section 7, `BRIEF.md`, and `EXP-RULES.md` (not only `JUDGE-QUEUE/README.md`).
4. **Name exact target paths and sibling-skill edits:**
   - In `WIRING.md` section 3, name the launcher header file explicitly (`~/sec/ledger/briefs/REMOTE-LANE-HEADER.md`, synced to `ops/tools/REMOTE-LANE-HEADER.md`) so the orchestrator knows which file to edit (all other 11 local/remote anchors in `WIRING.md` were verified verbatim).
   - Add the conflict-clearing edits for `clear-human-communication` (section 4 model-name ban, section 1 `On Qubes OS 4.3,` example, section 0 prose model) and `qubes-maintainer-review` (0b.1 and "Describe current branch state") directly into `WIRING.md`.
   - Note that `/srv/lanes/council.py` already loads `references/repos/<repo>.md` and both `SKILL.md` files; optionally also pass `references/families/<family>.md`.
5. **Re-run `build/gen_guides.py` cleanup (L1)** after fixing `clean_sources()` to eliminate remaining `data/*.json`, `prs/*.jsonl`, `, .`, `PR dataset:  (`, and `the GitHub PR export the PR export` artifacts across the 162 guides, and add `Models used:` to the 16 guides that still mention only `Written with AI assistance.`.
