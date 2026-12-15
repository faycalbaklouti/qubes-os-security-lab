VERDICT: install with the fixes below

Independent review of `/root/.omo/agent/skills/qubes-code-quality/` and `/root/.omo/agent/skills/qubes-description-quality/` (including `references/repos.md`, `references/examples.md`, and `references/templates.md`) against their cited primary sources, all 23 upstream clones under `/srv/qubes-lab/repos/` on `aws`, `FEEDBACK-ANALYSIS.md`, `RESEARCH.md`, `AGENTS.md`, lane rules, and existing skills.

Note on live updates during review: between 11:05 and 11:21 UTC on 14 Dec 2026, the installed skills and `AGENTS.md` were updated with the user's 14 Dec decisions (`[U14]`: keep full traces folded in PR bodies, drop `Co-authored-by: sisyphus-dev-ai` everywhere, keep `[kind:priority]` on titles in every project). All findings and `fixes.patch` are checked against that current installed state.

Overall assessment: the two-skill split, compact length (~150 lines each), fact-placement workflow, and empirical grounding in Qubes maintainer feedback are strong. Most cited Qubes quotes match live upstream threads verbatim. However, there are high-severity policy, deadlock, host-safety, CI-command, and self-consistency defects that will cause policy violations or block valid submissions if installed unchanged. All high-confidence skill fixes are supplied in `fixes.patch` (verified cleanly with `patch -p1 --dry-run` against `/root/.omo/agent/skills/`; installed files were not modified).

---

## High-severity findings

### H1. Mandatory AI disclosure omitted on replies and on Whonix/Kicksecure (policy violation risk)
- **Where:** `qubes-description-quality/SKILL.md` (`D2.1 #5`, `D5.1`, `D5.2`, `D5.3`, `D6 #12`); `references/examples.md` (Examples 5 and 6).
- **Problem:** `D5.2` states: `At most two sentences: what changed and where (...). Nothing else.` Examples 5 (modeled directly on `QubesOS/qubes-core-admin-linux#254`) and 6 omit `Written with AI assistance.`. Qubes OS's AI policy (`[QC]`, `AGENTS.md` rule 7, `qubes-maintainer-review` 0b.1, `REVIEW-RULES.md` step 3) mandates `Written with AI assistance.` on **every** PR body, issue, review, and comment on `QubesOS/*`, warning that repeated non-disclosure risks deprioritization, denial, or an account ban. Furthermore, `D2.1 #5` and `D6 #12` restrict disclosure to `QubesOS/*`, omitting `Whonix/*` and `Kicksecure/*`, even though `RESEARCH.md` section 3 verified that Whonix's `Policy_On_Artificial_Intelligence` carries the exact same mandatory disclosure and ban wording.
- **Fix (in `fixes.patch`):** Require `Written with AI assistance.` last on replies (`D5.1`-`D5.3`) as well as PRs and issues, widen `D2.1 #5` and `D6 #12` to cover `QubesOS/*`, `Whonix/*`, `Kicksecure/*`, and other disclosure-requiring projects (`C0.5`), remove `"Nothing else."` in `D5.2` in favor of `"Nothing else before the required disclosure line"`, and add the disclosure line to `examples.md` #5 and #6.

### H2. `D1.6` + `D6 #13` ("not longer than the longest of the last five merged") creates a hard deadlock
- **Where:** `qubes-description-quality/SKILL.md` (`D1.6`, `D6 #13`).
- **Problem:** `D6 #13` hard-blocks any PR longer than the longest of the last 5 merged PRs in the same repo (excepting a security-grounds paragraph). Measured live across 5 QubesOS repositories (last 5 merged PRs from `origin/main` merge history):
  - `QubesOS/qubes-vmm-xen` (`#222`, `#195`, `#192`, `#167`, `#171`): max **50 words**
  - `QubesOS/qubes-core-admin` (`#1028`, `#919`, `#925`, `#941`, `#996`): max **89 words**
  - `QubesOS/qubes-gui-daemon` (`#186`, `#183`, `#180`, `#179`, `#178`): max **125 words**
  - `QubesOS/qubes-desktop-linux-common` (`#74`, `#73`, `#72`, `#68`, `#64`): max **133 words**
  - `QubesOS/qubes-core-qubesdb` (`#86`, `#84`, `#79`, `#78`, `#77`): max **285 words**
  Maintainers routinely merge 10-50 word PRs with no proof link, no cherry-pick clause, and no AI disclosure. Under `D6 #13`, even `examples.md` Model 1 (`qubes-core-admin#1009`, 109 words, merged next day) and Model 2 (`qubes-core-admin#1029`, 196 words excluding security grounds) fail on `qubes-core-admin` (89-word ceiling). In addition, remote lanes on `aws2` have no GitHub token and anonymous `api.github.com` calls return HTTP 403 rate-limited.
- **Fix (in `fixes.patch`):** Change `D1.6` and `D6 #13` from a hard word-count cap to a tone/structure calibration check when API access allows, never overriding facts required by `D2.3`.

### H3. `C4.4` + `D2.5` conflict with `BRIEF.md`/`PROOF-RULES.md` on shared hosts and risk cross-lane qube collisions
- **Where:** `qubes-code-quality/SKILL.md` (`C4.4`), `qubes-description-quality/SKILL.md` (`D2.5`, `D2.6`).
- **Problem:** `C4.4` tells every lane unconditionally to `Name throwaway qubes by their role (work, vault, test-hvm)`, and `D2.5` asserts `because verbatim traces can't be renamed afterwards`. On shared bare-metal hosts (`perf2bm`, `perf3bm`) and shared nested labs (`aws3-lab-dom0`, `aws4-lab-dom0`, `e2e1-lab2-dom0`, `e2e1-lab3-dom0`), concurrent lanes must use unique per-lane qube names (`e2e-<lane>-*`, per `BRIEF.md` and `PROOF-RULES.md` step 3) or concurrent lanes creating/removing `work` or `test-hvm` will clobber each other's tests. `PROOF-RULES.md` step 3 already states the safe rule: role names in private labs, unique `e2e-<lane>-*` names on shared hosts mapped consistently to role names in published excerpts (with the mapping noted in the proof README).
- **Fix (in `fixes.patch`):** Align `C4.4`, `D2.5`, and `D2.6` with `PROOF-RULES.md` step 3.

### H4. `C5.4` + `C8 #12` block remote lanes that cannot sign commits
- **Where:** `qubes-code-quality/SKILL.md` (`C5.4`, `C8` intro, `C8 #12`).
- **Problem:** `ISSUE-FIX-RULES.md`, `REVIEW-RULES.md`, and `KIT-RULES.md` (after `wiring/*.patch`) instruct remote lanes to run `C8` before queueing while leaving commits unsigned (`the judge signs with C639016166787AC6`). Yet `C8` states `Any "no" blocks the submission` and row 12 requires an OpenPGP signature (`git log --show-signature`), which remote lanes on `aws2` cannot produce.
- **Fix (in `fixes.patch`):** Explicitly split lane vs judge responsibilities in `C5.4`, `C8` intro, and `C8 #12` (lanes verify author identity and tested tree; the judge signs at submission time and checks `git diff <tested> <signed>` is empty).

### H5. Live contradictions after the 14 Dec `U14` updates and unapplied `skill-patches/`
- **Where:** `qubes-description-quality/SKILL.md` (section 0, `D3.3`); `references/templates.md` (line 69); `qubes-code-quality/references/repos.md` (Mirage section); installed `clear-human-communication/SKILL.md` and `qubes-maintainer-review/SKILL.md`; `C0.2`/`D3.1` vs 14 Dec non-security stop.
- **Problems:**
  1. `qubes-description-quality` section 0 still states `"Everything else (full traces, ...) goes into the linked proof or nowhere"`, directly contradicting updated `D2.6`/`D6 #8` (`[U14]`: keep full traces folded in PR bodies).
  2. `qubes-code-quality` `C5.1` (`[U14]`) requires `[kind:priority]` on every issue and PR title in every project, but `qubes-description-quality` `D3.3` still limits it to `QubesOS/*`, `references/templates.md` line 69 still says `"The title suffix goes only where the maintainers asked for it (SUMMARY.md of the QUALITY-SKILLS lane explains why)"`, and `references/repos.md` (Mirage) implies omitting it from PR titles.
  3. **Outside the two new skills (do NOT apply `skill-patches/*-1-steer.patch` verbatim!):** `clear-human-communication/SKILL.md` and `qubes-maintainer-review/SKILL.md` still state `"Length targets are guidance for the visible prose, not hard caps"`, `qubes-maintainer-review` 0b.2/0b.5 still mandates the retired `perf(<component>): ` prefix, and `clear-human-communication` section 3 still uses the diff-narrating `#484` PR example. Importantly, the authoring lane's `skill-patches/*-1-steer.patch` were written **before** `[U14]` and still replace full-trace rules with `"at most two short verbatim excerpts"` — applying them now without updating them for `[U14]` would re-introduce the overruled 2-fold rule.
  4. The 14 Dec operational rule stops non-security submissions (tracker notes only; judge items only for verified security fixes and owed maintainer replies). `C0.2`, `C8 #2`, and `D3.1` do not note that active operational stops in `AGENTS.md` or lane briefs take precedence.
- **Fix (in `fixes.patch` for the two new skills):** Reconcile section 0, `D3.3`, `templates.md`, and `repos.md` with `[U14]`, and note operational-stop precedence in `C0.2`, `C8 #2`, and `D3.1`. Update `skill-patches/*-1-steer.patch` separately before applying them to the two older skills.

### H6. `D6` word-counter script bugs and URL inflation; incomplete/misfiring `D6` checks
- **Where:** `qubes-description-quality/SKILL.md` (`D6` script and rows #1, #2, #7, #12, #14).
- **Problems:**
  1. **Regex bug:** `re.sub(r'<details>.*?</details>', '', t, ...)` does not strip `<details open>` or any `<details ...>` with attributes (verified: counts 20 words instead of 3). Must be `<details\b[^>]*>.*?</details>`.
  2. **URL word inflation:** Under `D6`'s regex, a single tracker proof permalink counts as **11 words** (`https`, `github`, `com`, `faycalbaklouti`, `qubes-os-security-lab`, `blob`, `<sha>`, `proofs`, `<folder>`, `README`, `md`), and a before/after inline screenshot pair adds **24 words** — consuming **35 of the 60 words** allowed in Verification (and ~29 of 80 words in an issue's Additional information). This penalizes including required permalinks and screenshots.
  3. **Missing title and template gate:** None of the 14 checks in `D6` verify the title (`D3.3` symptom-not-fix, `<= 70` chars, Qubes terminology, `[kind:priority]` suffix), matching `qubes-issues` GraphQL template (`Minor bug report` for `:low`), or `Fixes` vs `Related to` accuracy (`qubes-maintainer-review` 0b.6).
  4. **Check #2 misfires:** `D6` says `run it last, every time` and `Every answer must be yes`, yet #2 (`Sentence 1 states the user-visible problem, with no path, function or identifier in it`) fails on every reply (`D5.1`-`D5.3`), every issue (whose first line is `### Qubes OS release`), and ordinary CLI/option names (`permissive`, `False`, `MSG_SERVICE_CONNECT`), widening `D2.1`'s `"no file, function or variable names"` to `"no ... identifier"`.
  5. **Check #7 ignores external PR templates:** Banning all headings/bullets in PR bodies breaks repositories outside `QubesOS/*` that ship mandatory `.github/PULL_REQUEST_TEMPLATE.md` sections.
- **Fix (in `fixes.patch`):** Fix `<details\b[^>]*>`, strip Markdown link destinations and collapse bare URLs to 1 token in the `D6` script, scope reply-inapplicable rows explicitly, align #2 with `D2.1` ("file path, function or variable name"; "Sentence 1 of Brief summary" for issues), allow external repo PR templates in #7, add title/template/`Fixes`-vs-`Related to`/Whonix-and-reply disclosure to #12, and check no rewriting of maintainer-quoted text in #13.

### H7. `references/examples.md` models violate their own skill rules and leak an internal lane ID
- **Where:** `qubes-description-quality/references/examples.md` (lines 3, 5-60, 89-99).
- **Problems:**
  1. **Internal lane ID leak (line 52):** Example 3's `Expected behavior` uses `Connection with ident L3UNMATCHED not requested or already handled`. `L3` is an internal audit lane ID (`L3a`/`L3b` submission-kit lanes) leaking into a model meant to teach `D6 #9` compliance.
  2. **Example 2 (`qubes-core-admin#1029`, lines 21-33) fails 4 hard `D6` checks:**
     - Paragraph 1 ("What breaks") is **71 words** (limit: 60 words).
     - Paragraph 2 ("Security grounds") omits `<attacker>`, `<what they control>`, `<boundary>`, `<precondition and prevalence>`, and `Shown:` required by `D4.1` and `D6 #11` (`"If a slot can't be filled from evidence, the item is bug, not sec"`).
     - Paragraph 4 ("Verification") is **6 sentences, 64 words** (limit: `3 sentences, 60 words`; ~73 words with a real permalink).
     - Trailer omits whether R4.3 is affected (`D2.1 #5`, `D2.3`, `D6 #12`).
  3. **Example 1 (`qubes-core-admin#1009`, lines 5-19):** Heading says `146 visible words`, but the quoted body counts **109 words** (146 was the pre-cut posted text). Sentence 1 opens with implementation internals and three identifiers (`The libvirt PCI template tested the string options permissive and no-strict-reset for truthiness, so False enabled them`), violating `D2.1 #1` / `D6 #2`, and omits a proof link without explaining that this historical PR predated both rules.
  4. **Example 3 (`qubes-issues#11331`, lines 35-60):** Heading says `213 visible words` (actual `D6` count is **214**), `### Brief summary` is **61 words** (> 60-word limit) with identifier `MSG_SERVICE_CONNECT` in Sentence 1, `Additional information` uses bare `daemon/qrexec-daemon.c:611` instead of a permalink (`D3.4`), and it models filing a code-analysis-only `[bug:low]` issue without a caveat that `C0.2` keeps such bugs in the tracker.
  5. **Examples 5 and 6 (lines 89-99):** Both omit `Written with AI assistance.` (see H1), and line 89 says `"That revision hasn't been done"` even though `GAP-REPORT.md` confirms `#254` was already reworked to marmarek's design.
- **Note on tone:** Aside from these structural/policy defects, the prose in `examples.md` reads cleanly and naturally: plain verbs, contractions, short sentences, zero chatbot puffery (`delve`, `leverage`, `robust`, `comprehensive`, em-dash chains, bold-headed bullets, helpdesk openers), zero lab hostnames or IPs.
- **Fix (in `fixes.patch`):** Rewrote Example 2 cleanly within every `D2.2`/`D4.1` budget (227 words, P1 60w/3s, P2 63w/2s with all `D4.1` slots, P3 45w/3s, P4 46w/3s, R4.3 note), sanitized `L3UNMATCHED` -> `UNMATCHED1` and tightened Example 3 (`Brief summary` 57w/3s, total 214w exact), corrected Example 1's word count (`109`, `146 as posted`) and added the historical-PR note, added `Written with AI assistance.` to Examples 5 and 6, and removed the stale line on `#254`.

---

## Medium-severity findings

### M1. Broken and inaccurate CI commands / layouts in `qubes-code-quality/references/repos.md` (and `C2.2`)
Verified directly against all 23 upstream clones in `/srv/qubes-lab/repos/` and live `QubesOS/qubes-continuous-integration/common.yml`:
1. **`qubes-linux-utils` (broken command):** `repos.md` gives `CFLAGS="--coverage -DCOVERAGE" make -C qrexec-lib check NO_REBUILD_TABLE=1`, omitting `LDFLAGS="--coverage"` from `.gitlab-ci.yml`. Because `qrexec-lib/Makefile` links with `-Wl,--no-undefined`, compiling with `--coverage` without `LDFLAGS="--coverage"` fails to link (`undefined reference to '__gcov_init'` / `'__gcov_exit'`, confirmed directly with `gcc`).
2. **`qubes-builderv2` (3 active CI jobs + runner omitted):** `raw/repo-practice.sh` truncated `.gitlab-ci.yml` at 200 lines (`show .gitlab-ci.yml 200`), while `qubes-builderv2/.gitlab-ci.yml` is 705 lines long. `repos.md` missed `lint` (`extends: .lint`, `DIR: qubesbuilder` -> `black -l80`), `mypy` (`mypy --install-types --non-interactive --junit-xml mypy.xml qubesbuilder`), `shellcheck` (`shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`) at lines 322-350, plus `./run-tests.sh`.
3. **`qubes-manager` (`C2.2` and `repos.md` risk formatting churn):** `C2.2` lists `qubes-manager` alongside `qubes-desktop-linux-manager` for `black -l88`, and `repos.md` tells agents to `format with black -l88 like the code around it`. Upstream `qubes-manager/.gitlab-ci.yml` does not include `common.yml`, runs no `black` job (`BLACK_ARGS` in `checks:tests` is unused), and files such as `qubesmanager/about.py`, `backup.py`, and `clone_vm.py` use single-quoted non-black style. Running `black -l88` on touched files will generate unrelated formatting churn.
4. **`qubes-core-qubesdb` (broken local fuzz command):** `repos.md` tells agents to run `make -C fuzz`. Unlike `qubes-core-qrexec/fuzz/Makefile`, `qubes-core-qubesdb/fuzz/Makefile` leaves `LIB_FUZZING_ENGINE` empty and `fuzz/db-daemon_fuzzer.c` defines `LLVMFuzzerTestOneInput` with no `main()`, so plain `make -C fuzz` fails to link unless `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer` is supplied.
5. **`qubes-desktop-linux-common` and `qubes-desktop-linux-manager`:** Summary lists `qubesappmenus/tests` (it is the file `qubesappmenus/tests.py`, plus `tests_integ.py`) and omits `qui/updater/tests/`; Details omits `PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter` on `qubes-desktop-linux-common` and `PYTHONPATH=~/core-admin-client:~/core-qrexec` on `qubes-desktop-linux-manager`'s `pylint` command.
6. **`mirage/qubes-mirage-firewall`:** Says Docker/Podman builds "must reproduce `qubes-firewall.sha256`" without explaining that code-changing PRs must update `qubes-firewall.sha256` to the new deterministic hash (as in `80bdb88`); lists `ocamlformat` as a PR check even though `.github/workflows/format.yml` triggers `on: [push]` (auto-committing); omits `test/test.sh` and `dune build`/`dune runtest` for upstream Mirage libraries (`mirage-qubes`, `mirage-net-xen`).
7. **`whonix-firewall`:** Omits that `.github/workflows/local-firewall-tests.yml` is gated by `if: vars.CI_ENABLED_ORG_AI_ASSISTED == 'true'` (so upstream PRs may skip it; run locally and live-test in a Whonix qube), and omits `tests/test_reloadfirewall_errexit.sh` and `usr/share/whonix-ws-firewall/unit_tests/stream_isolation_test`.
8. **`qubes-core-admin-client` and `qubes-mgmt-salt`:** `qubes-core-admin-client/pyproject.toml` sets `[tool.ruff.lint] select = ["ANN", "RUF045", "E501"]` (type annotations required on non-test `qubesadmin/` functions); `qubes-mgmt-salt` has legacy repo scripts in `tests/` and `qubes-mgmt-salt-dom0-qvm` has `tests/tests-salt-call` rather than `none`.
- **Fix:** All 8 corrected in `fixes.patch`.

### M2. Incomplete and flawed checks in `C8` (code final gate)
- **Where:** `qubes-code-quality/SKILL.md` (section 9, `C8` rows #2, #8, #9, #10, #11, #14, #15).
- **Problems:**
  - `C8` does not verify `C0.3` (no unanswered reviews on our open PRs), `C0.5` (project AI-policy gate — a lane can pass all 16 rows while submitting to Gentoo/NetBSD/QEMU/LLVM), `C0.6` (not XSA/point-release/issue-first for Mirage), `C4.3` (baseline-passing test split into commit 1), `C4.5` (in-process Codecov coverage / non-echo tests), `C4.6` (regression suite on `main` vs branch), `C5.2` (no fixup/merge commits), `C5.3` (no `Co-authored-by: sisyphus-dev-ai`), or packaging/manpage parity (`rpm_spec/*.spec*`, `debian/*.install`, `doc/manpages/*.rst`).
  - `C8 #15` demands `checkpatch clean` for all mailing-list patches. Running Linux's `scripts/checkpatch.pl` on a Xen patch flags Xen's 4-space indentation and own-line braces as errors.
  - `C8 #10` hard-codes `run on Qubes OS 4.3` with no mention of other real targets (Windows QWT, Whonix, Mirage, booted Linux/Xen).
  - `C8 #14` hard-codes `24 h passed` without `C6.2`'s `"unless the maintainer asked for speed"` exception.
- **Fix:** All updated in `fixes.patch`.

### M3. Missed lessons from `FEEDBACK-ANALYSIS.md` and workspace rules
- **From `FEEDBACK-ANALYSIS.md`:**
  1. `ben-grande/qusal#148` (section 4.3): fix upstream distro/library packages instead of adding downstream Salt/wrapper workarounds, and never place a security check inside an already-compromised trust domain (e.g., an endpoint check inside `sys-wireguard`).
  2. `qubes-issues#11391` (section 4.5): trace the wider verification/signature chain across components rather than checking one local call site.
  3. `qubes-gui-agent-windows#15` (section 4.3): `C1.2` cites `#15` only for `NUM_PAGES`, omitting omeg's sibling-state-mutation point (`SetVideoMode()` and capture dimensions).
  4. `freedomofpress/securedrop-workstation#2070` (section 4.5): on repos that accept PRs (and didn't request issue-first), open a PR instead of pasting an inline patch in an issue comment.
  5. `fwupd/fwupd#11575` (section 4.4) and `qubes-issues#11364` (section 4.2): check real-world network/protocol side effects beyond mocks and validate user-workflow premises.
- **From `EXP-RULES.md`, `GAP-REPORT.md`, and `qubes-maintainer-review`:**
  6. `D4.1` never states the Qubes threat-model rule from `EXP-RULES.md` that DoS-only findings (without cross-qube confidentiality or integrity impact), dom0-on-dom0, and intra-VM root-on-root are `bug`, not `sec` — despite `GAP-REPORT.md` catching two live mislabeled DoS items (`#11413`, `qubes-dist-upgrade#26`).
  7. `qubes-code-quality/SKILL.md` omits `rpm_spec/*.spec*` / `debian/*.install` / `doc/manpages/*.rst` parity, Fedora + Debian multi-distro testing for VM-side changes, and in-process Python Codecov coverage (`qubes-maintainer-review` sec 5).
- **Fix:** Core lessons (`qusal#148`, `#11391`, `#15` sibling state, `#2070` open PR, DoS-only threat-model rule, packaging/manpage/multi-distro/Codecov checks) added in `fixes.patch`.

### M4. Missing ecosystem requirements (Xen, Linux, Whonix/Kicksecure, Mirage)
- **Xen (`C7.2`, `C7.5`, `C8 #15`):** Missing MISRA C rules (`docs/misra/rules.rst`, highlighted at the top of Xen's `CODING_STYLE`), `scripts/get_maintainer.pl` -> `xen-devel@lists.xenproject.org`, `security@xenproject.org` in Cc for public security mails (`BRIEF.md`), `Backport:` tags (`sending-patches.html`), and warning not to run Linux `checkpatch.pl` on Xen patches.
- **Linux (`C7.2`, `C7.4`, `C7.5`):** Missing plain-text-only mail format (no HTML, no line wrapping), `W=1` clean builds, checking subsystem subject prefixes (`git log --oneline <file>`), `--in-reply-to` threading for v2+, and `Documentation/process/security-bugs.rst` note (`AGENTS.md` sec 7).
- **Whonix/Kicksecure (`D2.1`, `D5`, `D6 #12`, `repos.md`):** Missing mandatory AI disclosure (`Policy_On_Artificial_Intelligence`), `CONTRIBUTING.md` legal agreement notice, `Kicksecure/*` vs `Whonix/*` upstream package ownership, and gated CI + extra tests in `whonix-firewall`.
- **Mirage (`C0.6`/`C8 #2`, `repos.md`):** Missing `qubes-firewall.sha256` update workflow for code changes, `format.yml` push-only trigger, `dune build`/`dune runtest` for upstream Mirage libraries (`mirage-qubes`, `mirage-net-xen`), and `C8` enforcement of palainp's issue-first requirement.
- **Fix:** Added in `fixes.patch`.

### M5. Source-citation inaccuracies (spot-checked 30+ rules against primary sources)
Eight cited sources do not support the specific claims attached to them:
1. **`C4.4` (`[QTR]`):** Says `Name the repository the packages came from (current or current-testing)`, omitting `security-testing`, which `testing.html` explicitly defines and workspace `AGENTS.md` section 3 requires.
2. **`C0.4` (`[KS]`):** Cites `https://www.kicksecure.com/wiki/Contribute` (`"Any major modification should be discussed in Kicksecure forums beforehand"`). That quote is in the **Wiki Editing** section (step 1 of editing wiki pages), not the software/PR contribution section.
3. **`C5.2` (`[QSRC]`):** Cites `source-code.html` for `"No fixup or merge commits in a PR. After a review, follow REVIEW-RULES.md: add one revision on top, and force-push only when..."`. `source-code.html` mentions none of those (it only says `"Never mix different changes into one commit!"`).
4. **`D4.1` (`[SL]`):** Cites `sethmlarson.dev/slop-security-reports` for security-grounds formatting (and `RESEARCH.md` claims it says `"show the reproduction"`). The post never mentions reproductions or security-grounds slots; it argues against using LLMs for vulnerability detection or submitting without human review.
5. **`D1.3` (`[TAT]`):** Cites Tatham's `bugs.html` for limiting reports to one example, 6 output lines, or a 3x3 table. Tatham gives no such cap and emphasizes providing enough detail so developers need not ask follow-up questions.
6. **`D1.6` (`[FA]`):** Cites `FEEDBACK-ANALYSIS.md` for comparing against "the last five merged PRs in the same repository". `FEEDBACK-ANALYSIS.md` only measured our 8 merged QubesOS PRs and 6 PRs from one other contributor, not the last 5 merged PRs per repo.
7. **`D2.6` (`[QIT]`):** Cites `issue-tracking.html` (which recommends collapsible sections for "long, nonessential content" on *issues*) for full-trace PR folds; also `D2.6`'s example `<summary>` (`"Before and after on Qubes OS 4.3.2..."`) contradicts its own rule to use one fold per run.
8. **`C5.1` / `C2.6` (`[QS]`):** `coding-style.html` recommends ~50-character subjects (not 60; 60 comes from `qubes-maintainer-review` sec 5), and does not mention fixed-width wire types (`@HW42` in `qubes-maintainer-review` sec 5), repo error helpers (`#20`), or Hungarian notation (Windows repos).
*(Minor slips noted in `RESEARCH.md` outside the installed skills: attributes QEMU's `AI-used-for:` tag to `code-provenance.html` when it is defined in `llm-usage.html`, and attributes `"one bug per report"` to Mozilla's `bug-writing.html` where it does not appear.)*
- **Fix:** All installed-skill citations corrected in `fixes.patch`.

---

## Low-severity findings

### L1. Uncheckable / fuzzy thresholds in hard rules
- `C3.1`: `"above about 30"` -> specify `> 30` changed non-test lines (`insertions + deletions` via `git diff --numstat`, excluding tests).
- `C5.1`: `"at most about 60 characters"`, `"usually in 2-8 lines"` -> specify `<= 60` characters and `2-8 lines (max 10)`.
- `D3.3`: `"about 70 characters"` -> specify `<= 70` characters.
- `D5.1`: `"Wait a while after a long human post"` -> specify a concrete wait (at least 1 hour; 24 h for PR reviews per `C6.2`).
- **Fix:** Tightened in `fixes.patch`.

### L2. Dangling internal lane references and broken section key
- `qubes-code-quality/SKILL.md` (lines 106, 117), `qubes-description-quality/SKILL.md` (line 124), `examples.md` (line 3), and `templates.md` (line 69) cite bare `QUALITY-SKILLS-20261214 lane` / `SUMMARY.md of the QUALITY-SKILLS lane` instead of full paths (or stating the reason inline).
- `D6 #14` cites `(D0)`, whereas Section 0 has no `D0` label (`## 0. What a good description is`).
- **Fix:** Replaced with full `/srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/...` paths, inline justification in `templates.md`, and `(section 0)` in `D6 #14`.

### L3. Minor review-safety omissions
- `C6.1` does not remind agents to check live body edit history (`userContentEdits`) before in-place body edits (`qubes-maintainer-review` 4.1).
- `D6` does not verify that edits never rewrite maintainer-quoted text (`D2.9`, `D3.8`).
- **Fix:** Added to `C6.1` and `D6 #13` in `fixes.patch`.

---

## Accuracy spot-check ledger (24 rules verified against primary sources)

| Rule | Cited source | Result | Notes |
|---|---|---|---|
| `C0.1`, `C0.4` | `[QC]` `contributing.html` | Verified | Exact quotes on accountability and overwhelming human review capacity confirmed. |
| `C0.1` | `[PY]` `devguide.python.org/getting-started/ai-tools/` | Verified | `"able to explain their proposed changes in their own words"`, well-scoped PRs without churn confirmed. |
| `C0.4` | `[KS]` `kicksecure.com/wiki/Contribute` | **Mismatch** | Quoted forum-discussion rule is in the Wiki Editing section, not code PRs. |
| `C0.5` | `[QEMU]`, `[LLVM]`, `[GEN]`, `[NBSD]` | Verified | All 4 policies verified verbatim (QEMU human-written commit/cover/issue/reply, LLVM human PR descriptions, Gentoo ban, NetBSD tainted-code rule). |
| `C0.2`, `C5.3` | `[M06016]` qubes-devel | Verified | Exact quotes on prioritizing user-reported issues and unique commit author confirmed. |
| `C0.3` | `[B06014]` qubes-devel | Verified | `"prefer PRs that were already submitted"` confirmed. |
| `C0.6`, `C0.4` | `[#227]`, `[#229]`, `[#230]`, `[#1427]`, `[#9]` | Verified | All 5 GitHub PR threads verified verbatim against live GitHub pages. |
| `C1.2`, `C6.2` | `[F101]`, `[#15]`, `[#16]`, `[#20]`, `[#241]` | Verified (partial on `#15`) | Forum post 101 and PR comments verified; `C1.2` omitted `SetVideoMode()` from `#15`. |
| `C1.3`, `C1.4` | `[#254]`, `[#255]`, `[#999]`, `[#362]`, `[#13]` | Verified | Maintainer comments verified verbatim on live GitHub pages. |
| `C2.1`, `C2.3`, `C2.4` | `[QS]` `coding-style.html` | Verified | `untrusted_` prefix, PEP 8 link, 80-col, `"coding kung-fu"`, no code in headers, `const`, CRLF on Windows all confirmed. |
| `C2.2` | `[CI]` `common.yml` + 23 repo clones | **Partial mismatch** | `common.yml` `.lint`/`.shellcheck` verified, but `qubes-manager` does not run `black`, and `repos.md` has 8 command/path/omission errors (M1). |
| `C2.5`, `C2.6` | `[QS]`, `[#484]`, `[#30]`, `[#86]` | **Partial mismatch** | `#484` ctypes, `#30` parens, `#86` initializer verified; `C2.6` over-attributes fixed-width types / Hungarian names / error helpers to `[QS]`. |
| `C3.2`, `C3.4`, `C3.5` | `[#703]`, `[#364]`, `[#999]`, `[#1005]` | Verified | Exact maintainer quotes confirmed on live GitHub pages. |
| `C4.1`, `C4.2`, `C4.3` | `[QAT]`, `[TOB]`, `[#1006]` | Verified | `automated-tests.html`, Trail of Bits 8 Dec 2026 playbook (three arms, 21 of >130 regressions), and ben's `#1006` commit-split quote confirmed. |
| `C4.4` | `[QTR]` `testing.html`, `[#366]` | **Partial mismatch** | `#366` verified verbatim; `testing.html` defines `current`, `security-testing`, and `current-testing` (`C4.4` omitted `security-testing`). |
| `C5.1` | `[QS]`, `[GCL]`, `80bdb88` | **Minor mismatch** | `80bdb88` verified in clone; `[QS]` says ~50 chars (not 60). |
| `C5.2` | `[QSRC]` `source-code.html` | **Mismatch** | `source-code.html` does not discuss fixup/merge commits, review revisions, or force-pushing. |
| `C5.4` | `[QCS]` `code-signing.html` | Verified | OpenPGP signing and `keyserver.ubuntu.com` confirmed. |
| `C6.4`, `C6.5` | `[GHC]`, `[R19]` | Verified | Google `"clarify the code itself"` and reynir's `#19` quote confirmed. |
| `C7.1`-`C7.5` | `[LCA]`, `[LGC]`, `[LSP]`, `[XSP]`, `[XCS]` | Verified (gaps in M4) | Both Linux `coding-assistants.html` and Xen `sending-patches.html` literally forbid AI `Signed-off-by`; Xen 4-space/80-col verified; MISRA C & Xen recipients omitted. |
| `D1.3` | `[TAT]` `bugs.html` | **Mismatch** | Tatham does not prescribe a 1-example / 6-line / 3x3-table cap. |
| `D1.5`, `D0` | `[GHO]`, `[CURL]` | Verified | Ghostty and curl quotes confirmed verbatim. |
| `D1.6` | `[FA]` `FEEDBACK-ANALYSIS.md` | **Mismatch** | `FEEDBACK-ANALYSIS.md` never measured the last 5 merged PRs per repo; rule deadlocks empirically (H2). |
| `D2.6`, `D3.2`, `D4.1` | `[QIT]`, `[TPL]`, `[QSEC]`, `[SL]` | **Partial mismatch** | All 5 `QubesOS/qubes-issues/.github/ISSUE_TEMPLATE/*` files match `templates.md` verbatim; `[QSEC]` confirmed; `[QIT]` is for issues, not full-trace PR folds; `[SL]` does not mention reproductions or security-grounds slots. |

---

## Follow-up outside `fixes.patch`

1. **Do not apply `QUALITY-SKILLS-20261214/skill-patches/*-1-steer.patch` as written:** they predate `[U14]` and would overwrite the user's 14 Dec `"Keep full traces"` decision in `qubes-maintainer-review` and `clear-human-communication` with `"at most two folded excerpts"`. Regenerate those two steer patches so they (a) keep full traces folded per `[U14]`, (b) turn visible-prose length targets into hard caps pointing to `qubes-description-quality`, (c) remove the retired `perf(<component>): ` prefix in `qubes-maintainer-review` 0b.2/0b.5, and (d) update the `#484` PR example in `clear-human-communication` section 3.
2. **Apply `fixes.patch`** with `patch -p1 -d /root/.omo/agent/skills < fixes.patch` (and the same on the workstation skills root + `ops_sync.py` / `RESUME.md`).
