# Core administration family: shared practice, differences, and corrections to the general skills

Repositories: qubes-core-admin (qubesd), qubes-core-admin-client (`qubesadmin` and the `qvm-*` tools), qubes-core-libvirt (libvirt packaging), qubes-core-admin-addon-whonix and qubes-core-admin-addon-kicksecure (qubesd extensions). Per-repository guides are in `repos/`. Numbers count human commits since 2024-12-14 and human merged PRs among the 200 most recently updated PRs per repository; AI-assisted accounts (hippalectryon-0, whose commits also appear as `anon <@>`, and bhuvan-somisetty), PRs with an AI disclosure, our own account and bots are counted separately (method at the end).

## 1. What holds across the family

| | core-admin | client | libvirt | whonix add-on | kicksecure add-on |
|---|---|---|---|---|---|
| Human commits since Dec 2024 | 500 | 238 | 14 | 26 | 10 |
| Subject median / p90 (chars) | 43 / 60 | 39 / 58 | 27 / 44 | 35 / 63 | 24 / 64 |
| Subjects with a `component:` prefix | 31% | 30% | 6 of 14 | 2 of 26 | 2 of 10 |
| Commits with a body | 58% | 56% | 5 of 14 | 10 of 26 | 4 of 10 |
| Single-commit merged PRs | 73% of 229 | 73% of 115 | 2 of 3 | 19 of 28 | 3 of 3 |
| Merged human PRs: visible words median / p90 | 37 / 118 | 20 / 81 | 6 / 36 | 12 / 80 | 30 / 56 |
| Same, contributors who aren't maintainers | 61 (14 PRs) | 37 (21) | 3 (13) | 40 (14) | 47 (2) |
| Our own PRs: visible words median | 504 (27 PRs) | 541 (9) | none | 463 (1) | none |

- One merger. Marek Marczykowski-Górecki merges every PR with `Merge remote-tracking branch 'origin/pr/N'` (229 of 229 PR merges in core-admin, 115 of 115 in the client, all in the others). Every commit lands in history as written and the PR title never does. He does not squash for contributors because it "would invalidate commit signature, which I'd like to preserve" ([client #499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)), so contributors squash review fixes themselves ([core-admin #790](https://github.com/QubesOS/qubes-core-admin/pull/790)).
- Versions and changelogs belong to Marek. He made 72 of the 73 `version ...` commits across the five repositories since Dec 2024; specs use `Version: @VERSION@` and `%changelog` `@CHANGELOG@`, and the client's `debian/changelog` changes only in his version commits. PRs never touch them.
- PRs target `main` (4.4 development). Marek cherry-picks to `release4.3` with `-x` (137 cherry-pick lines in core-admin since June 2025). Contributors say whether 4.3 is affected ("Still affects 4.3.", [client #490](https://github.com/QubesOS/qubes-core-admin-client/pull/490)).
- Commit subjects are imperative with no final period (3 of 788). The default is a capitalized sentence; a prefix is used mainly for `tests:` (80 of 500 in core-admin) and for a few areas (`storage/reflink:`, `q-dev:`, `qvm-template:`, `ci:`). After a prefix the word is lowercase (97% core-admin, 94% client).
- Bodies are short: median 3 lines, p90 7-9, wrapped at 72. Issue lines go last. The lead maintainer writes `Fixes QubesOS/qubes-issues#N` or a bare `QubesOS/qubes-issues#N` line; Ben Grande writes `For: <url>` (116 lines in core-admin and client) and `Fixes: <url>`; Whonix's Aaron Rainbolt writes `Fixes: <url>`.
- Only one form is machine-read as a fix: the builder's issue notifier matches `fixes` or `closes` followed by a space and `QubesOS/qubes-issues#N` or a GitHub URL, and then labels the issue as the package moves through testing and stable (QubesOS/qubes-builderv2-github 4d5630ed, `githubbuilder/notify_issues.py:45-50`, used at 442-506). `Fixes:` with a colon only counts as a mention.
- Changes are small: the median human commit touches 1 file and 5 (core-admin) or 9 (client) non-test lines; p75 24 and 23, p90 83 and 64.
- PR descriptions are plain prose: headings in 2% of human PRs (core-admin, client), bullets in 8-14%, no `<details>` folds and no images in any human PR. Companion PRs in other repositories are linked in 38% (core-admin) and 58% (client) of PRs, with `Requires:`, `For:` or `related:` lines.
- CI on GitLab from QubesOS/qubes-continuous-integration templates; qubesos-bot posts an "OpenQA test summary" on PRs (65 core-admin, 61 client, 16 libvirt PRs in the data); maintainers start extra runs with `openQArun ...` comments and retry pipelines with `PipelineRetry`.
- Python files carry the "The Qubes OS Project" license header (LGPL-2.1+ in core-admin and client, GPL-2.0+ in the add-ons); reST docstrings; untrusted values named `untrusted_*`; errors raised as the project's own exception hierarchy (`qubes.exc`, `qubesadmin.exc`).
- Reviewers repeatedly ask for: a test that shows the bug, the design that fits the whole system rather than the issue, the file's existing style, squashed history without merge commits, upgrade compatibility, and documentation for new options or interactions (per-repo guides, section 7).

## 2. Where the repositories differ

| | core-admin | client | libvirt | add-ons |
|---|---|---|---|---|
| CI checks | pylint, pytest under coverage, mypy, black `-l80` on `qubes/` | pylint, `python3 -m build`, unittest under coverage | RPM build (runs libvirt's `meson test`), openQA | pylint only |
| Formatter | black on the whole tree | none in CI; half converted, black only in separate commits | upstream libvirt style inside patches | black, not enforced |
| Templates | `r4.3/` | `devel/` | `devel/` | `r4.2/` and `r4.3/` |
| Tests | `qubes/tests/`, `test_NNN_` names enforced by pylint | `qubesadmin/tests/`, `expected_calls` mock | libvirt's own suite in `%check` | none; dom0 manual test |
| Packaging | dom0 RPM; `Makefile` lists Admin API methods | RPM, Debian, Arch; manpages checked at build | patch files + `PatchNNNN:` lines | RPM; `Requires:` on core-admin |
| Typing | optional, mypy-checked | wanted (ruff `ANN` config), not CI-checked | n/a | rare |
| Upstream | n/a | n/a | patches must go upstream; libvirt refuses AI-generated patches | Whonix maintainers co-review |

## 3. Corrections to the installed skills

Each item names the rule, what is wrong for this family, the evidence, and the text to put in its place.

### qubes-description-quality

1. Section 0 and D2.2, budgets far too high for this family. The skill says merged QubesOS PRs have "a median of 190 visible words" and sets "target 150 words, limit 250". Here the human medians are 6-37 words and even other contributors' p75 is 14-126 (table above); our 37 PRs in the family have a median of 504-541. A 150-word target is four times what maintainers write. Ben Grande on [core-admin #905](https://github.com/QubesOS/qubes-core-admin/pull/905): AI "also tends to generate very verbose descriptions". Replace the "Whole visible text" row of the D2.2 table with:
   > | Whole visible text | the target and limit in `qubes-code-quality/references/repos/<repo>.md` when it exists (core-admin 60/120, client 40/80, libvirt 30/60, whonix 50/90, kicksecure 40/80); otherwise target 150, limit 250 |
   and add under the table: "The part budgets above are ceilings, not quotas: in repositories with a guide, what breaks, cause and fix, and verification usually fit in three to five sentences in total."
   Change D6 row 1 to: "Visible words within the limit (PR: the repository guide's limit, else 250; issue 300; reply 80; cover letter 200), and each part within its budget".

2. D2.1 item 5, missing companion-PR lines. 38-58% of human PRs here link the PR they depend on or pair with. Replace item 5's first clause with:
   > 5. Trailer lines: `Fixes ...` or `Related to ...`; `Requires: <PR url>` for each PR in another repository that must merge first (client changes that need qubesd, an add-on that needs core-admin); a clause on whether 4.3 is affected and the change cherry-picks; then `Written with AI assistance.` last ...

3. D2.6, folds. The user's decision stands, but no human PR in this family has a fold (0 of 228 merged human PRs). Add at the end of D2.6: "In repositories where no human PR uses folds (the core-admin family), put all folds after the trailer lines, keep each `<summary>` under ten words, and never repeat a folded fact in the visible text."

4. D2.8, confirmed. One-commit PRs whose body is the commit message, or "See commit message", are normal ([core-admin #972](https://github.com/QubesOS/qubes-core-admin/pull/972), [kicksecure #1](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/1)). No change.

### qubes-code-quality SKILL.md

5. C5.1, prefix default and the issue line. "Use `component: summary` when the repo prefixes subjects" leaves the default unclear, and agents over-prefix: the excluded AI-assisted commits in core-admin prefix 82% of subjects (median 53 characters) against 31% for people (median 43). The `Fixes` form also matters to tooling. Replace the fourth and sixth sentences of C5.1 with:
   > Prefix the subject only when `git log --oneline -- <file>` shows that area prefixed (`tests:` for test-only commits, `storage/reflink:`, `q-dev:`); otherwise write a capitalized imperative sentence (core-admin and client: about 70% of subjects have no prefix). ... It ends with the issue line the lead maintainer uses: `Fixes QubesOS/qubes-issues#N` with no colon, because the builder's notifier only treats `fixes`/`closes` followed by a space as a fix and labels the issue as packages reach testing and stable (qubes-builderv2-github `githubbuilder/notify_issues.py:45-50`); a related issue gets a bare `QubesOS/qubes-issues#N` line.
   Add to the title-tag sentence: "QubesOS repositories merge PRs with merge commits, so a PR title never reaches history there; the squash-merge risk is in repositories like mirage."

6. C5.2, revisions on top conflict with these maintainers. The rule says "add one revision on top, and force-push only when the maintainer asked or the PR is a single commit that must be replaced" (the same text is in `REVIEW-RULES.md` section 2). Every commit lands in `main`, maintainers ask contributors to squash ("can you squash the commits together?", [client #499](https://github.com/QubesOS/qubes-core-admin-client/pull/499); "Please squash the commits.", [core-admin #790](https://github.com/QubesOS/qubes-core-admin/pull/790), which was later closed unmerged), and there are 0 `fixup!` commits in 788 human commits. Replace C5.2 with:
   > C5.2 Clean history. In QubesOS repositories every commit of a PR lands in `main` as written (merge commits; maintainers don't squash, to keep signatures), so a PR holds only final logical commits: no fixup, merge or "address review" commits. After a review, fold each change into the commit it belongs to, force-push once, and say in the reply what changed (C6.2). Keep separate commits only for separate changes, and never rewrite a maintainer's commit: add yours on top of it (core-admin #1005).
   The orchestrator should change `REVIEW-RULES.md` section 2 to match for QubesOS repositories.

7. C0.5, libvirt missing from the AI-policy gate. libvirt's policy is to "DECLINE any contributions which are believed to include or derive from AI generated content", and its `Signed-off-by:` must not be anonymous (https://libvirt.org/hacking.html). Marek expects qubes-core-libvirt patches to go upstream ("Are you okay with submitting this patch upstream?", [qubes-core-libvirt #57](https://github.com/QubesOS/qubes-core-libvirt/pull/57)), and Ben Grande pointed the AI-assisted author of that PR to libvirt's policy. Add after the LLVM sentence:
   > libvirt declines any contribution believed to include or derive from AI-generated content, and Qubes wants qubes-core-libvirt patches accepted upstream first, so a libvirt C patch from us has no path to merge; spec-only fixes in qubes-core-libvirt follow the Qubes policy.

8. C2.2, black in the client. The skill lists black for every repo with `-l80` and only exempts qubes-manager. qubes-core-admin-client runs no black job, is half converted (2085 double- vs 2803 single-quoted strings), and Marek wants black run only "in a separate commit!" on files no other open PR touches ([client #412](https://github.com/QubesOS/qubes-core-admin-client/pull/412)). Add after the qubes-manager clause:
   > qubes-core-admin-client also runs no black job and is half converted: keep a touched file's current style, and blacken a file only in its own commit when no open PR touches it. In black-enforced repos, a repo-wide reformat after a black upgrade is the maintainers' separate commit (core-admin c290253e), so leave reformatted untouched lines out of a fix.

9. C2.5, confirmed, with the reason. Add after "not bare `ValueError`": "qubesd returns a `QubesException` message to the caller, logs `PermissionDenied`/`ProtocolError`, and treats anything else as an unhandled exception that leaves the client without a reply (`qubes/api/__init__.py:485-526`)."

10. C2.3, confirmed; name the helpers. Add: "In qubesd use the existing helpers: `self.enforce()`, `self.enforce_arg()`, `self.validate_number()`, `self.fire_event_for_permission()` before acting, `self.fire_event_for_filter()` for listings, `qubes.vm.validate_name`, and `vm.untrusted_qdb` for QubesDB data (repos/qubes-core-admin.md, section 2)."

11. C4.1, core-admin runner changed. `./run-tests` in qubes-core-admin now runs pytest under coverage (since 940d5804, Nov 2026), and arguments go to pytest; `python3 -m qubes.tests.run` remains the dom0 runner and needs new modules listed in `load_tests` (`qubes/tests/__init__.py:1873`). Replace the parenthesis in C4.1 with: "(`./run-tests` in qubes-core-admin is pytest, `./run-tests qubes/tests/api_admin.py -k name`; `python3 -m qubes.tests.run` in dom0; `run-tests` in the client is unittest discover; `run-tests.sh`)".

12. C4.4, packaging details that break builds. Add: "In qubes-core-admin-client a new or changed option needs its manpage text in the same PR, or the package build fails (`qubesadmin/tools/dochelpers.py:153`, run by the spec's `make -C doc man`); a new command also needs a `man_pages` entry in `doc/conf.py`. In qubes-core-admin a new `admin.*` method needs its name in `ADMIN_API_METHODS_SIMPLE` in `Makefile`. In qubes-core-libvirt a new patch needs its `PatchNNNN:` line in `libvirt.spec.in`."

13. New rule (add as C2.7), versions and changelogs. Nothing in the skill says who bumps versions; here only Marek does (72 of 73 version commits). Add:
   > C2.7 Don't bump versions. Never edit `version`, `rel`, `debian/changelog` or an `@CHANGELOG@` placeholder in QubesOS repositories; the maintainer bumps them in standalone `version X` commits. If a change needs a newer dependency, say so in the PR (`Requires: <PR url>`) instead of raising `Requires:` in the spec, unless asked.

14. C3.1, confirmed. The 30-line threshold sits near the p75-p80 of human commits (median 5-9 non-test lines, p75 23-24). No change.

15. C4.3, scope. Ben asked for a tests-first split on our [core-admin #1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), but most human fixes put their test in the same commit (37% of core-admin code commits include tests; 16% of commits are separate `tests:` commits). Replace the first sentence with: "Split commits only when adding tests for behaviour that already works on `main`: those go into a first commit, described as `main`'s behaviour; a fix carries its own failing-before test in the same commit."

### qubes-code-quality references/repos.md

16. qubes-core-admin row: "47 / 62; prefix in half" counted the AI-assisted commits (82% prefixed) with the human ones. Replace with "43 / 60 (people, since Dec 2024); 31% prefixed, mostly `tests:`, otherwise a capitalized sentence". In the details, replace "Commit body ends with `Fixes QubesOS/qubes-issues#N` (21 of 300) or `For: <url>` (ben)" with "Issue lines: `Fixes QubesOS/qubes-issues#N` (Marek; the form the builder reads as a fix), bare `QubesOS/qubes-issues#N` for related, `For: <url>` (Ben)". Add: "`./run-tests` is pytest; test methods must match `test_NNN_name` (`.pylintrc:63`)".

17. qubes-core-admin-client row and details: "pylint, ruff config" suggests ruff runs. Replace the Lint column with "pylint only (black, mypy and ruff are in `pyproject.toml` groups but not in CI; ruff in `future-dev`)" and the details' ruff sentence with "`pyproject.toml` configures ruff to require annotations on non-test functions, but CI doesn't run it; annotate new non-test functions anyway. black: only in separate commits on files no open PR touches (#412). CI uses the `devel/` templates." Replace "a changed option changes its manpage in the same commit" with "in the same PR; the package build fails on an undocumented option (`qubesadmin/tools/dochelpers.py:153`)".

18. Missing rows. Add:
   > | qubes-core-libvirt | RPM build runs libvirt `%meson_test`; openQA | none (libvirt style inside patches) | n/a | none in repo | 27 / 44; plain sentences, `ci:`, patch subjects keep libvirt prefixes (`libxl:`) |
   > | qubes-core-admin-addon-whonix, -kicksecure | builds only | `checks:pylint` (`PYTHONPATH=test-packages python3 -m pylint qubeswhonix` / `qubeskicksecure`) | 80 | none (stubs in `test-packages/`) | 24-35 / 63; capitalized sentences, no prefix |
   with the details: "qubes-core-libvirt: a patch is `git format-patch` output with `Signed-off-by:`, applied by `%autosetup -S git_am`, listed as `PatchNNNN:` in `libvirt.spec.in`; Marek bumps `rel` and rebases the queue; patches must be upstreamable, and libvirt refuses AI-generated patches." and "Add-ons: `features-request` handlers let only templates set flags and never clear them; check that a qube exists before setting `netvm`/`default_dispvm`; use `active_template`; change both add-ons together when logic is shared; keep old policy lines until users have upgraded."

19. Header note of repos.md: "Commit statistics cover the last 300 non-merge commits" mixes AI-assisted commits into the norms in repositories where they are a large share (core-admin: 93 of 593 commits since Dec 2024). Replace with: "Commit statistics cover human non-merge commits since 2024-12-14; AI-assisted accounts, AI-disclosed PRs and our own commits are excluded."

## 4. Counterexamples worth remembering

- Our PRs here are 14 to 27 times longer than the human median, with headings in 33-100% of them and folds in 78-100%. Ben's request on [core-admin #1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), "write the PR description and commit messages instead of making AI do it", is the direct feedback.
- marmarek on our [core-admin #999](https://github.com/QubesOS/qubes-core-admin/pull/999): three passes over the rules and "excessive micro-optimization".
- AI-assisted PRs closed for contradicting a deliberate design ([core-admin #985](https://github.com/QubesOS/qubes-core-admin/pull/985)), for a wrong premise ([client #418](https://github.com/QubesOS/qubes-core-admin-client/pull/418)), or superseded by the maintainer's own smaller fix ([core-admin #913](https://github.com/QubesOS/qubes-core-admin/pull/913), [#917](https://github.com/QubesOS/qubes-core-admin/pull/917)).

## 5. Method

- Code read at: qubes-core-admin e4f81ba169bc, qubes-core-admin-client 9bd168a0688e, qubes-core-libvirt 7f449469129c, qubes-core-admin-addon-whonix cc2b3689c8e0, qubes-core-admin-addon-kicksecure a889f1999fff; CI templates qubes-continuous-integration 47b178b862fb; notifier qubes-builderv2-github 4d5630ed3c3c.
- Commits: `git log --since=2024-12-14 --no-merges`, numstat for sizes, merges for PR granularity (`data/commit-stats-*.json`, `data/commits-*.csv`, `data/merges-*.json`, `data/trailers-per-author.json`, `data/new-defs-annotations.json`).
- PRs: the 200 most recently updated PRs per repository from the GitHub API (fewer where the repository has fewer), collected 14 Dec 2026 (`prs/<repo>.jsonl`). Visible words use the D6 script of qubes-description-quality (folds, fenced code and link targets removed); the counts are in `data/pr-stats-*.json`, `data/prs-*.csv` and `data/family-pr-words.json`.
- Review requests: 1045 maintainer comments (marmarek, ben-grande, marmarta, piotrbartman, fepitre, DemiMarie, Guiiix, andrewdavidwong, Zrubi) in core-admin and the client, classified by keyword (`data/review-categories-core-admin-client.json`), then read by hand; every quote was checked verbatim against the data (`data/verified-quotes.json`).
- Exclusions: AI-assisted accounts, any PR whose body discloses AI use (except marmarta's core-admin #887, which says no code was generated), our account faycalbaklouti, bots. Maintainer comments on excluded PRs still count as evidence of what maintainers ask for.
