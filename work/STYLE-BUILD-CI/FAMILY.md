# Build, CI and test infrastructure family: what holds, what differs, and corrections to the installed skills

Covers 18 repositories: qubes-builderv2, qubes-builderv2-github, qubes-builder, qubes-builder-rpm, qubes-builder-debian, qubes-builder-archlinux, qubes-linux-template-builder, qubes-template-configs, qubes-template-whonix, qubes-template-kicksecure, qubes-gentoo, qubes-rpm, qubes-release-configs, qubes-infrastructure, qubes-infrastructure-mirrors, qubes-continuous-integration, openqa-tests-qubesos, tests-hw-setup. Per-repository guides are in `repos/`, the shared template-script guide in `shared/template-content.md`, numbers in `data/`.

Method: anonymous clones of each default branch (and the active branch where the default is stale) on 2026-12-14; `git log --since=2024-12-14 --no-merges` (1,043 commits after excluding bots, our account, the AI account `hippalectryon`, an `anon` identity and a `you@example.com` placeholder), with the last 150 commits added where a repository had fewer than 30 recent ones; the orchestrator's PR dataset (up to 200 PRs per repository, 992 PRs, 840 merged by maintainers and regular contributors). Visible words are counted the way `qubes-description-quality` D6 counts them (folds, code blocks and URLs removed).

## 1 What holds across the family

- **One person decides.** marmarek merged every merged PR in 16 of the 17 repositories that have PRs (fepitre merges qubes-gentoo; the QubesOS Kicksecure fork has none, and Whonix and Kicksecure merge in their own repositories) and gives most reviews (65 of 112 in openqa-tests-qubesos, 144 of 231 in qubes-builderv2, 124 of 156 in qubes-builder-rpm, 68 of 82 in qubes-builder-debian). He runs the change before merging: openQA jobs, template builds, the builder itself.
- **Descriptions are short.** Merged human PRs have a median of 5 visible words (p75 22, p90 49, n = 840); maintainers 3, outside contributors 18.5 (p75 41, p90 91, n = 152). 33% are empty, 0.4% use headings, none uses `<details>` (`data/family-pr-summary.json`). For a one-commit PR the commit message is the description.
- **Commit messages explain why, briefly.** Subjects have a median of 24-49 characters per repository, imperative, no final period (0-9%). Bodies, when present, are 1-4 lines wrapped at 72 that give the reason ("It's EOL.", "Needed to upload packages."). Maintainers also push terse one-liners straight to `main` ("Fix yaml syntax", "Try again" in qubes-continuous-integration); those are not a model for a PR.
- **Issue references are plain lines.** In the 1,043 recent commits: 145 bare `QubesOS/qubes-issues#N` lines, 30 `Fixes`/`Closes QubesOS/qubes-issues#N` (or full URL), 1 `Fixes:` with a colon, and 10 `Fixes: <sha> "<subject>"` lines for follow-ups to an earlier commit (`data/issue-reference-forms.json`). The form is functional, see correction B1.
- **Signed history in everything the builder fetches**: 99.7-100% of commits and merges in builderv2, builderv2-github, builder-*, release-configs, infrastructure, CI. Not in openqa-tests-qubesos (15% of commits, no merges) or tests-hw-setup (1%).
- **Versions belong to maintainers.** All 67 `version X.Y.Z` commits in qubes-infrastructure are marmarek's; qubes-rpm and qubes-linux-template-builder the same; Gentoo bumps come from fepitre's tool (qubes-gentoo PR #22). PRs never bump.
- **The owning layer wins.** Across the family reviewers move fixes to where they belong: services and dependencies into packages (builder-debian #12, #32, #36, #82; builder-rpm #12, #137; builder-archlinux #14, #56), test setup into `extra-files/system-tests/dom0.sls` (openqa #22), generic plugins free of distribution special cases (builderv2 #233), Whonix changes into Whonix's repository (template-whonix #9).
- **Existing users and older releases keep working.** Configs (builderv2 #136), `qb` behaviour (#173), dependencies on bookworm (#216), R4.0/R4.1 test paths (openqa #8, #18), stored past jobs (openqa #38), Ubuntu sharing Debian scripts (builder-debian #28).

## 2 Where the repositories differ

| Repository | State | CI checks | Tests | Commit subjects | PR words (median, outside contributors) |
|---|---|---|---|---|---|
| qubes-builderv2 | active | black -l80, mypy (fedora:40), shellcheck (grep), pytest jobs, Codecov | pytest in `tests/` | 64% `component:` (lowercase after) | 22 |
| qubes-builderv2-github | active, maintainers only | black, mypy, pytest (manual except `test` branch) | pytest | 31% prefixed | none (all maintainer) |
| openqa-tests-qubesos | active | none | the openQA run itself | 8% prefixed, capitalized | 23 |
| qubes-builder-rpm | template scripts active, rest legacy | template builds, shellcheck (grep, no `-x`) | build + boot template | 26% prefixed | 15 |
| qubes-builder-debian | same | template builds (incl. whonix-gateway) | same | 47% prefixed | 12 |
| qubes-builder-archlinux | same, community-driven | template build | same | 18-44% prefixed | 17 |
| qubes-release-configs | active, maintainers only | none | `qb config get-*` | 79% `R4.3:`/`devel:` | 13 (one PR) |
| qubes-continuous-integration | active, maintainers only | none (manual openQA pipeline) | component pipeline with `CI_BRANCH_REF` | 31% `R4.3:`/`devel:`/tool | 16 (one PR) |
| qubes-infrastructure | active, maintainers only | dom0 RPM build | Salt on a test system | 10% prefixed, short | 69 (two PRs) |
| qubes-infrastructure-mirrors | quiet | black + pylint, build | none | plain | 21 (one PR) |
| tests-hw-setup | one maintainer's lab | none | on the hardware | 14% prefixed, unsigned | none |
| qubes-gentoo | release branches, slow review | none | emerge in a Gentoo template | 95% `category/package:` | 26 |
| qubes-rpm | dormant since 2024 | r4.0/r4.1 build | smoke test, package matrix | plain | none |
| qubes-template-whonix, -kicksecure | QubesOS copies; builds use Whonix/Kicksecure repos | none | none | Patrick's short lowercase | none |
| qubes-builder, qubes-linux-template-builder, qubes-template-configs | retired (builder v1) | r4.1 leftovers | none | plain | 13.5-17.5 (none for template-configs) |

## 3 Corrections to the installed skills

Each item: what the skill says, what the data shows, and the replacement text.

### A. qubes-description-quality

**A1. Visible-word budget (section 0 and D2.2) is far too loose for this family.** Its 150-word target is 8 times the outside contributors' median here (18.5) and its 250-word limit almost 3 times their p90 (91). The skill calibrates on "merged QubesOS PRs have a median of 190 visible words" and sets a target of 150 and a limit of 250. Here the median is 5 and the outside-contributor p90 is 91; the longest merged human description in 840 PRs has 363 words. Our six open PRs in this family have 244-613 visible words (builderv2 #272, #273, #274; builder-rpm #161; builder-archlinux #83; gentoo #41). Add after the D2.2 table:

> In build, CI and test repositories (qubes-builderv2, qubes-builderv2-github, openqa-tests-qubesos, qubes-builder-rpm, -debian, -archlinux, qubes-infrastructure, qubes-infrastructure-mirrors, qubes-release-configs, qubes-continuous-integration, qubes-gentoo) the visible text has a target of 60 words and a limit of 120. Merged human PRs there have a median of 5 visible words; outside contributors 18.5, p90 91 (840 PRs). The required facts (what breaks, verification sentence, proof link, issue line, disclosure) fit in that budget; the folds stay as decided (U14) with one-line summaries.

**A2. Shape (D2.1).** The five-part shape produces paragraphs these maintainers don't write. Replace the D2.1 lead with:

> For a one-commit PR in a build, CI or test repository, the description is the commit message body (two to six lines: what was wrong and why this change), then one verification sentence with the proof link, the issue line, the folds and the disclosure line. Use the separate "what breaks" paragraph only when the title and commit body don't already say it. Evidence: 33% of merged human PRs in these repositories have an empty body and none uses headings or folds.

**A3. The "4.3 affected / cherry-pick" clause (D2.1 item 5, D6 row 12) doesn't apply to most of this family.** qubes-builderv2, qubes-builderv2-github, openqa-tests-qubesos, the builder-* repositories, qubes-continuous-integration and tests-hw-setup have no release branches (only `main`/`master` and topic branches); one builder serves every release. Replace with:

> Add the clause only where the repository keeps release branches (in this family: qubes-infrastructure `release4.x`, qubes-release-configs, qubes-gentoo `release4.x`, qubes-rpm `release4.x`). Leave it out elsewhere.

**A4. Issue references in PR bodies (D2.1 item 5, D6 row 12).** Add:

> Outside qubes-issues, write the full form, `Fixes QubesOS/qubes-issues#N` or the full issue URL; a bare `#N` points at the wrong repository (ben-grande on qubes-builderv2 #263). Release-tracking issues (a new Fedora or Debian release) get a bare `QubesOS/qubes-issues#N` line, never `Fixes`.

**A5. openQA evidence (D2.6).** Add:

> For openqa-tests-qubesos the proof is the openQA job: link `https://openqa.qubes-os.org/tests/<id>#step/<module>/<n>` in the visible verification sentence; fold only the relevant part of the job log. Maintainers verify by running the job themselves (13 of 68 PR threads carry run links).

### B. qubes-code-quality

**B1. The issue-reference form drives automation (C5.1).** qubes-builderv2-github's notifier comments on every qubes-issues ticket a commit message mentions (`issue_re`, `githubbuilder/notify_issues.py:50`). It announces "package containing the fix uploaded" for an issue only when the commit says `Fixes` or `Closes`, then one space, then `QubesOS/qubes-issues#N` or a full issue URL (`fixes_re`, lines 45-49, case-insensitive). `Fixes: <url>` with a colon is not recognised as a fix. Replace the last sentence of C5.1 with:

> It ends with the issue reference the repo uses: `Fixes QubesOS/qubes-issues#N` (no colon) when the package built from this commit fixes the issue, or a bare `QubesOS/qubes-issues#N` line when it only relates to it. The update bot comments on every referenced issue and announces fixes from `Fixes`/`Closes` lines on upload (qubes-builderv2-github `githubbuilder/notify_issues.py:45-50`), so a wrong `Fixes` tells users a fix is in testing when it isn't. To fix an earlier commit in the same repository, add `Fixes: <short sha> "<subject>"` (used by marmarek in qubes-builderv2 `8a6617b`, qubes-continuous-integration `6df97c0`).

**B2. Subject conventions differ by repository (C5.1).** "Use `component: summary` when the repo prefixes subjects" is right but too vague. Add:

> In this family: qubes-builderv2 prefixes 64% (`windows:`, `example-configs:`, `tests:`, `ci:`) and continues in lowercase; qubes-release-configs and qubes-continuous-integration prefix the release (`R4.3:`, `devel:`, `R4.3, devel:`); qubes-gentoo uses Gentoo's `category/package: summary` in 95% (so its subjects run 49-57 characters, an exception to the 60-character rule only because of the prefix); openqa-tests-qubesos and qubes-infrastructure mostly use plain capitalized sentences (8% and 10% prefixed). See `references/repos/<repo>.md`.

**B3. Signing is described as universal practice; it isn't (C5.4).** "Every commit on QubesOS/* is OpenPGP-signed" is false for openqa-tests-qubesos (15% of recent commits, 0 of 24 merges) and tests-hw-setup (1.3%). Replace the first sentence of C5.4 with:

> Sign every commit submitted to QubesOS/*. Repositories that the builder fetches verify maintainers' signed tags, and reviewers notice unsigned contributor commits ("Your commit is not signed, intentional?", qubes-builderv2 #226; qubes-builder-archlinux #15). openqa-tests-qubesos and tests-hw-setup are not built and most of their history is unsigned, but signing costs nothing there either.

**B4. Test rules for repositories without a test suite (C4.1, C4.2, C4.4).** 15 of the 18 repositories have no unit tests (only qubes-builderv2, qubes-builderv2-github and the retired qubes-linux-template-builder do), and openqa-tests-qubesos is itself a test suite ("I don't think this repo has any tests, there are no packages built here.", marmarek on openqa-tests-qubesos #36). The three-arm unit test and "build as package and install" don't fit them, and C3.2 forbids inventing a harness. Add to C4.1:

> Where the repository has no test suite, the proof is a run of the real thing: for openqa-tests-qubesos the openQA job with the changed module passing (and still passing or skipped on the older release it supports); for template scripts in qubes-builder-rpm/-debian/-archlinux a builderv2 template build of every affected flavor plus a boot of the template; for qubes-continuous-integration a component pipeline run with `CI_BRANCH_REF` set; for qubes-infrastructure the README's `qubesctl` steps on a disposable test system. Don't add a unit-test framework to such a repository.

**B5. Repositories that aren't ours to patch (C0.6).** Add:

> In the build and CI family: qubes-builder, qubes-linux-template-builder, qubes-template-configs and the builder v1 parts of the builder-* repositories are retired; marmarek closes PRs there with "Legacy builder not relevant anymore" (qubes-builder #189, #210). Whonix and Kicksecure template changes go to Whonix/qubes-template-whonix and Kicksecure/qubes-template-kicksecure, branch `trixie`, which the builder actually fetches (builderv2 `example-configs/qubes-os-r4.3.yml:55-60`; "You don't need to update this repo", qubes-template-whonix #9). qubes-release-configs, qubes-continuous-integration, qubes-infrastructure and tests-hw-setup are run by the maintainers; outside PRs there are rare and usually overtaken by a maintainer commit (qubes-continuous-integration #4). Gentoo version bumps come from fepitre's tool (qubes-gentoo #22).

**B6. Clean history needs no wait for a review (C5.2).** The rule holds and the family adds evidence: "Please squash fixup into original commit" (qubes-builderv2 #215), `git rebase -i --autosquash` (#181), "There is still `WIP` in the commit message" (#246), a branch of reverted commits rebuilt by cherry-picking (qubes-builder-archlinux #6). Add those citations to C5.2; no text change.

**B7. Realistic threat models (C0.4).** Add the citation: hardening against a timing attack in the builder's qrexec services was declined because the attack was "a very strong assumption, false in practice" (qubes-builder #199).

### C. qubes-code-quality references/repos.md

**C1. Shared jobs paragraph.** Replace "The `.shellcheck` job runs `shellcheck -x -e SC1117` on every shell script git tracks." with:

> The `.shellcheck` job runs `shellcheck -x -e SC1117` on every tracked file that `file --mime-type` reports as `text/x-shellscript`, skipping `.j2`, `.tpl` and `.jinja` templates (`common.yml:24-39`). qubes-builderv2 and qubes-builder-rpm run their own grep-based job instead (`shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`; builder-rpm without `-x`). The `.lint` job installs unpinned black and pylint from `fedora:latest`, and maintainers reformat when black's style changes ("Reformat with black 26.5.1", qubes-infrastructure-mirrors `3832a0a`).

**C2. qubes-builderv2 row and details.** Replace the subject-style cell "the lab clone is shallow (1 commit), so check upstream `git log`" with "45 / 63; 64% prefixed (`windows:`, `example-configs:`, `tests:`, `ci:`), lowercase after the prefix". In the details add: "No pylint (no `.pylintrc`). mypy runs on a `fedora:40` image. Pytest jobs list their targets explicitly: a new test module must be added to a job's `PYTEST_TARGETS`. Codecov comments on PRs and reviewers read it. Reuse `qubesbuilder.common.sanitize_line`, `is_filename_valid`, `deep_check` and `VerificationMode` for untrusted input. Options are documented in README under 'Qubes builder configuration'."

**C3. Missing rows.** Add one-line rows pointing to the per-repository guides for qubes-builderv2-github (black, mypy, pytest via `./run-tests.sh`), openqa-tests-qubesos (no CI; openQA run), qubes-builder-rpm/-debian/-archlinux (template build jobs; builder-rpm shellcheck), qubes-infrastructure-mirrors (black + pylint on `qubesmirror`), qubes-release-configs, qubes-infrastructure and qubes-continuous-integration (maintainer-run).

## 4 What our own submissions in this family show

Six of our PRs are open here (opened 2026-12-09 to 2026-12-12), none with a reply yet: qubes-builderv2 #272, #273, #274, qubes-builder-rpm #161, qubes-builder-archlinux #83, qubes-gentoo #41. Each body is about 4 KB with 244-613 visible words, 3-7 times the outside contributors' p90 of 91, in repositories where a third of merged PRs have no body at all. The per-repository guides list the norms to meet when these PRs are revised.
