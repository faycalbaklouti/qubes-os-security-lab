# The qubes-app-* family: shared conventions, differences, and corrections to the general skills

Covers 13 repositories: qubes-app-linux-gpg-sign, -img-converter, -input-proxy, -pdf-converter, -snapd-helper, -split-gpg, -split-gpg2, -split-ssh, -usb-proxy, qubes-app-shutdown-idle, -thunderbird, -u2f and -yubikey. Code was read at each repository's `main` on 14 Dec 2026 (SHAs in each guide and in data/commit-stats.csv). There are 266 non-merge commits since 2024-12-14 (168 in the norm set) and 484 PRs from the 14 Dec 2026 dataset (389 merged in the norm set). Per-repository guides are in repos/; the numbers are in data/.

## 1 Who defines the norm

- The norm set is the work of maintainers and the Qubes team (GitHub association MEMBER, plus ben-grande, marmarta, HW42 and DemiMarie, who are on the team without that flag) and of regular human contributors.
- Left out: bots and deleted accounts (1 PR), our own account (7 PRs), and AI-assisted submissions marked as such (13 PRs: hippalectryon-0; "Generated with Claude Code" in u2f [#42](https://github.com/QubesOS/qubes-app-u2f/pull/42); legoktm's disclosed split-gpg [#115](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/115)). Also left out are agent-style submissions without disclosure (25 PRs). These are Jayant-kernel's 22 pdf-converter PRs, his split-gpg2 [#33](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/33) and img-converter [#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25) (all with identical "Validation:" command lists ending in `git diff --check`, a literal `\n\n` in pdf-converter [#52](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/52), and "in this Windows shell"), and alex-mazzariol's u2f [#41](https://github.com/QubesOS/qubes-app-u2f/pull/41) (bold "Motivation/Changes/Notes" sections, "Happy to adjust"). Their commits (31) are left out of the commit statistics too. The reviewers' comments on them are kept, because those are the maintainers' words. Details: data/classification.md.

## 2 What holds across the family

### Merging, versions, branches

- marmarek merges everything: 388 of 389 merged norm PRs. A merge is a `Merge remote-tracking branch 'origin/pr/N'` commit, so **each PR commit lands in history as written**. There is no squash, and the PR title never becomes a commit.
- Version bumps are the maintainer's own `version X.Y.Z` commits, which touch only `version` and `debian/changelog` (plus `__version__` in u2f). Since 2022, every such commit in all 13 repositories is marmarek's except initial packaging (gpg-sign, split-ssh), one large ITL migration (u2f) and one feature PR (yubikey [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22)). The Debian changelog lists **commit subjects verbatim**, grouped by author (`7cf7339070`, `ae8b6034f7`), and the RPM changelog is generated (`@CHANGELOG@`). A PR never bumps a version.
- One `main` branch serves all supported releases (marmarek on img-converter [#9](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/9): "master branch of qubes-app-* repos applies to both"). The exception is usb-proxy, where `release4.3` stops at 4.3.8 and `main` moves on. snapd-helper and thunderbird also keep old `release4.2` branches.
- Commits must be OpenPGP-signed (split-gpg [#36](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/36), input-proxy [#15](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/15)). PRs carry no fixup or merge commits (split-gpg2 [#11](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/11), pdf-converter [#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39)). CI tests the PR merged with its target branch, so a rebase only to re-run CI isn't needed (marmarek on shutdown-idle [#26](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/26)).

### CI

- GitLab CI comes from the shared `qubes-continuous-integration` templates: package builds for dom0 and Fedora, Debian, Ubuntu and Arch templates, plus install and reproducible-build jobs. **No repository in the family extends the shared `.lint` (black) or `.shellcheck` jobs.** Repo-specific checks exist only in pdf-converter (pylint, unittest), split-gpg2 (pylint, `mypy --strict`, unittest), u2f (pylint, mypy, pytest), shutdown-idle (unittest under xvfb), usb-proxy (mypy) and yubikey (shellcheck on one file).
- Integration tests are `qubes.tests.extra` test cases registered through the `qubes.tests.extra.for_template` entry point and run by openQA in dom0 (split-gpg, split-gpg2, split-ssh, usb-proxy, input-proxy, pdf-converter). 133 of 484 PRs carry a qubesos-bot "OpenQA test summary". In a disposable test dom0 they run with `sudo -E python3 -m qubes.tests.run -v <module>/<Class>_<template>`; the argument is a name prefix (`qubes/tests/run.py` epilog), and `--list` shows the names.
- `PipelineRetry`, `PipelineRefresh` and `openQArun` comments are maintainer commands (136 uses in the dataset); contributors don't post them.

### Code

- The `untrusted_` prefix marks data from another qube until it is checked (761 identifiers in 8 repositories; data/untrusted-prefix-counts.json). The checks sit where the data enters, through each repository's own gate: split-gpg `sanitize_string_from_vm()` and the getopt allow-list, split-gpg2 the `Filtered` exception and `\A...\Z` regexes, usb-proxy `_sanitize()` on `untrusted_qdb`, input-proxy capability ANDing, pdf-converter `MAX_IMG_*` limits, gpg-sign the `/* sanitize start */` markers, split-ssh `case` allow-lists. Each guide names the helper to reuse.
- Allow-lists, never deny-lists. Packaged policies are deny-all (split-ssh, input-proxy) or restricted to a fixed target (u2f to sys-usb, pdf-converter to `@dispvm`).
- Both ends of a service, and dom0 versus template packages, update independently, and reviewers check that mixed versions work (split-gpg [#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90), pdf-converter [#38](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/38) and [#7](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/7), usb-proxy [#61](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/61) and [#60](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/60), u2f [#31](https://github.com/QubesOS/qubes-app-u2f/pull/31)). This is the most frequent design objection in the family.
- Errors are short ASCII messages to stderr with a non-zero exit (C, sh) or chained exceptions with a message (Python: `raise X("...") from e`; split-gpg2 [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12)). VM-supplied text is sanitized before it is logged or shown (usb-proxy [#41](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/41), pdf-converter [#51](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/51)).
- Readable over clever: indices instead of pointer arithmetic (split-gpg [#111](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/111)), no assert spam (split-gpg [#50](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/50)), no handling of never-happening cases at the cost of clarity (split-gpg2 [#2](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/2)), no one-call wrappers (pdf-converter [#44](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/44)).

### Commits (norm set, n=168, since 2024-12-14)

| Measure | Value |
|---|---|
| Subject length median / p90 | 36 / 58 characters; 9 of 168 over 60 |
| `component: summary` | 52% (`tests:` 47, `ci:` 12, `q-dev:` 9, `rpm:` 8, `fix:` 4) |
| Case after a prefix | lowercase 86, uppercase 2 |
| Case without a prefix | capitalised 78, lowercase 2 |
| Ends with a period | 1 |
| Has a body / body lines (median) | 73% / 3 |
| Issue lines in 123 bodies | bare `QubesOS/qubes-issues#N` 18, `Fixes ...#N` 6, `Resolves ...#N` 3, URL forms 7 |
| Trailers | `Fixes` 4 (including `Fixes: <sha> "<subject>"`), `Reported-by` 3, no `Signed-off-by` from the team |

Committers: marmarek 94, Simon Gaiser 16, Piotr Bartman-Szwarc 16, Demi Marie Obenour 8, Ben Grande 6, Ali Mirjamali 6.

### PR descriptions (merged norm PRs)

| Set | n | Visible words median / p75 / p90 | Headings | Bullets | Folds | Test notes |
|---|---|---|---|---|---|---|
| all | 389 | 10 / 28 / 54 | 0.3% | 3.6% | 0% | 3.9% |
| since 2024-12-14 | 76 | 23 / 46 / 72 | 0% | 6.6% | 0% | 3.9% |
| maintainers and team | 294 | 6 / 22 / 42 | 0% | 2.7% | 0% | 2.4% |
| other humans | 95 | 25 / 49 / 74 | 1.1% | 6.3% | 0% | 8.4% |
| agent-style (left out) | 23 | 95 / 119 / 134 | 22% | 91% | 0% | 13% |
| ours | 7 | 490 / 537 / 552 | 86% | 14% | 100% | 86% |

A typical merged body is the commit message itself, or one to three plain sentences of why, plus the issue line. Results come from CI, codecov and openQA, not from pasted logs.

### What reviewers ask for (recurring, across repositories)

1. Mixed-version compatibility (5 repositories, 8 threads; see above).
2. Tests in the repository's framework, plus updates to tests that openQA shows failing: split-gpg [#78](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/78), [#81](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/81), [#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90); split-gpg2 [#2](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/2), [#3](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/3), [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12), [#13](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/13); pdf-converter [#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39), [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46), [#57](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/57); usb-proxy [#32](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/32), [#39](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/39), [#51](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/51); split-ssh [#1](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1).
3. The owning layer or repository: split-gpg [#4](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/4), [#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107); img-converter [#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23), [#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25); pdf-converter [#50](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/50) (extend the existing plugin); input-proxy [#36](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/36) (policy via the qrexec argument); split-ssh [#2](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/2) (the Ansible collection).
4. Input validation and sanitizing: pdf-converter [#7](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/7), [#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39), [#51](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/51); usb-proxy [#32](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/32), [#41](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/41); u2f [#41](https://github.com/QubesOS/qubes-app-u2f/pull/41), [#44](https://github.com/QubesOS/qubes-app-u2f/pull/44).
5. Commit and PR hygiene: issue named in the commit (input-proxy [#36](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/36), [#16](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/16)), behaviour changes stated in the commit message (split-gpg [#80](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/80)), the explanation in the commit message rather than a code comment (u2f [#42](https://github.com/QubesOS/qubes-app-u2f/pull/42)), formatting or CI split out (pdf-converter [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46), shutdown-idle [#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25)), signed commits, squashed fixups.
6. Real-system testing of the user path: pdf-converter [#37](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/37) (GUI and CLI), u2f [#42](https://github.com/QubesOS/qubes-app-u2f/pull/42) and [#31](https://github.com/QubesOS/qubes-app-u2f/pull/31) (real browser and token), yubikey [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22).
7. Docs and packaging kept in step: split-gpg2 [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12) (README and example config), pdf-converter [#53](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/53) (man page, `Suggests:`), split-gpg2 [#15](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/15) (dependency on the right package), shutdown-idle [#10](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/10) (`Provides` on rename).

Rejection signals (36 closed-unmerged norm PRs): superseded by a maintainer rework or another PR (u2f [#28](https://github.com/QubesOS/qubes-app-u2f/pull/28), [#29](https://github.com/QubesOS/qubes-app-u2f/pull/29); split-gpg [#14](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/14); usb-proxy [#42](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/42)), fix at the wrong layer (split-gpg [#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107)), against established names (split-gpg [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/12), [#13](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/13); usb-proxy [#6](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/6)), special cases that make options inconsistent (split-gpg2 [#29](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/29)), a wrong diagnosis (split-gpg [#79](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/79)), and incomplete changes (u2f [#30](https://github.com/QubesOS/qubes-app-u2f/pull/30)).

## 3 Where the repositories differ

| Repository | Code | CI beyond builds | Tests | black `-l80` state | Prefix habit | Merged PR words (norm, median) |
|---|---|---|---|---|---|---|
| split-gpg | C, bash | none | openQA integration | tests only | `tests:` | 17 |
| split-gpg2 | Python (typed) | pylint, `mypy --strict`, unittest | unit + openQA | integration tests only | `tests:` | 17 |
| split-ssh | sh | none | openQA integration | tests clean | none yet | 34 (n=2) |
| usb-proxy | Python, sh | mypy, openQA include | dom0 unit + openQA | `qubesusbproxy/` clean | `q-dev:` | 11 |
| input-proxy | C, Python, sh | none | openQA + fuzz harness | no | rare | 19 |
| u2f | Python | pylint, mypy, pytest | pytest | no | `fix:` / `refactor:` (Piotr) or plain | 4 |
| yubikey | bash | shellcheck | none | n/a | rare | 3 |
| pdf-converter | Python | pylint, unittest, docs | unit + openQA | newer modules | `ci:`, `tests:` | 6 (46 since Dec 2024) |
| img-converter | Python scripts, sh | none | none (library elsewhere) | no | rare | 5 |
| gpg-sign | C | none | none | n/a | none | no norm PRs |
| snapd-helper | sh | none (r4.1/r4.2 only) | none | n/a | `debian:`, `spec:` | 4 |
| shutdown-idle | Python | unittest (xvfb) | unit | no | rare | 6 |
| thunderbird | JS (XUL) | none (r4.1/r4.2 only) | none | n/a | `debian:` | 6 |

## 4 Corrections to the installed skills

Each item gives the rule as installed, what the family data shows, and the exact replacement text. "Family" means the 13 repositories above.

### qubes-code-quality

**K1. C2.2 (black) is wrong for this family.** The skill says to pass CI's checks including "black with its line length (`-l80` default...)". No repository here runs black in CI. Black would change files in 8 of the 9 repositories that contain Python, rewriting whole modules in some: `splitgpg2/__init__.py` 1,195 changed lines, `qubesinputproxy/tests.py` 533, u2f 26 of 28 files (black 25.1 runs; data/code-metrics.json). Replacement:
> **C2.2 Pass CI's exact checks.** Run the commands that repository's CI runs (`references/repos/<repo>.md`, or `references/repos.md`), and nothing stricter: pylint with the repo's `.pylintrc`, mypy with CI's flags (`--strict` in split-gpg2), shellcheck where CI runs it. Run black only where CI runs it, or on a file that is already black-clean (`black -l80 --check <file>` reports no change); otherwise match the surrounding formatting and never reformat lines you didn't change. No new warnings; build without warnings.

**K2. C2.6 "no code in headers" is too strict for split-gpg.** split-gpg keeps its option allow-lists as tables in `src/gpg-common.h` (`:124`, `:255`), and marmarek sends contributors there ([#4](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/4), [#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107)). Replacement for the clause:
> ... no new code in headers, except where the repository keeps data tables in a header by design (split-gpg's option tables in `src/gpg-common.h`): extend those in place ...

**K3. Mixed-version compatibility is missing.** It is the most frequent design objection in the family (split-gpg [#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90), pdf-converter [#38](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/38) and [#7](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/7), usb-proxy [#61](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/61) and [#60](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/60), u2f [#31](https://github.com/QubesOS/qubes-app-u2f/pull/31)). New rule after C3.3:
> **C3.3a Old and new must work together.** The two ends of a qrexec service, and dom0 and template packages, are updated separately. A change keeps new-client/old-server and old-client/new-server working, or makes the old side fail safely. Optional imports of new core APIs get their own `try/except ImportError` (usb-proxy `6331e91233`), and a hard requirement becomes a version bound in the spec (usb-proxy `82f3f11473`). Don't tighten a protocol when the tightening brings no user value ("This will break if somebody upgrades server but not the client", split-gpg [#90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90)).

**K4. qrexec policy semantics are missing.** Reviewers ask what a policy line now grants and what the default should be (u2f [#43](https://github.com/QubesOS/qubes-app-u2f/pull/43), [#44](https://github.com/QubesOS/qubes-app-u2f/pull/44); input-proxy [#36](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/36)). New rule after C2.3:
> **C2.3a Policy arguments are an interface.** When a change adds a qrexec service or changes what its argument means, state what a policy line allowing it grants, keep the packaged default at deny (or `ask` for new, more powerful services), refuse unknown argument values, and build argument names from a local table rather than a library's enum names (u2f [#44](https://github.com/QubesOS/qubes-app-u2f/pull/44)).

**K5. Version bumps are not mentioned.** Every `version X.Y.Z` commit since 2022 is the maintainer's, apart from initial packaging (section 2). New rule in C3:
> **C3.7 Versions are the maintainer's.** Never edit `version`, `debian/changelog` or version constants (`qubesctap/__init__.py`). The maintainer's `version X.Y.Z` commit does that, and it copies your commit subjects into the Debian changelog.

**K6. C4.1 doesn't cover `qubes.tests.extra`.** Six family repositories keep their integration tests there. Add to C4.1:
> Repositories that ship dom0 integration tests register them under the `qubes.tests.extra.for_template` entry point (`tests/setup.py` or `setup.py`); openQA runs them. Run them only in a disposable test dom0, with `sudo -E python3 -m qubes.tests.run -v <module>/<Class>_<template>`; they create and delete `test-inst-*` qubes.

**K7. C4.3 (tests-first split) is stricter than this family's practice.** No reviewer here asked for it. Fixes land with their test in one commit (usb-proxy `b2d6bfa176`, `fe01df6`; u2f `bce4153d31`), or the test comes as the next commit (split-gpg2 `ce3d443` then `d7e75a3`). What reviewers do ask is to keep formatting and CI changes out of feature commits (pdf-converter [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46), shutdown-idle [#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25)). AGENTS.md limits the split to substantial test coverage, so the skill should say the same. Replacement:
> **C4.3 Split commits when adding substantial test coverage** (AGENTS.md rule 5): tests that already pass on `main` go into the first commit, described as `main`'s behaviour; the fix and the tests that fail without it go into the second ([#1006]). A single regression test belongs in the fix's commit. Formatting of existing code, CI changes and unrelated cleanups always get their own commits (pdf-converter [#46](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/46), shutdown-idle [#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25)).

**K8. C5.1 is right on length but should be precise on case, body and trailers.** Data (section 2): median 36, p90 58; lowercase after a prefix (86 to 2), capitalised without one (78 to 2); 27% of maintainer commits have no body; body median 3 lines. Replacement for the middle of C5.1:
> The subject is imperative with no final period, at most 60 characters (family median 36, p90 58). With a `component:` prefix the verb is lowercase (`tests: fix setting up IMAP on Whonix`); without one it is capitalised (`Fix OOB write in process_in`). Subjects appear verbatim in the Debian changelog. The body, wrapped at 72, says what was wrong and why in 1-8 lines (family median 3). It may be left out only when the subject says everything. It ends with `Fixes QubesOS/qubes-issues#N` for a fix, or a bare `QubesOS/qubes-issues#N` line for related work. `Fixes: <sha> "<subject>"` names the commit being repaired, and `Reported-by:` credits a reporter (`9502b1cf28`, `56d7a969c9`).

**K9. C5.2 should say how to re-run CI.** Add:
> Don't rebase or force-push only to re-run CI: it tests the PR merged with its target branch, and a maintainer's `PipelineRetry` refreshes it (shutdown-idle [#26](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/26)).

### qubes-description-quality

**D1. D2.2 budgets are too loose for this family.** Merged norm PRs since 2024-12-14 have a median of 23 visible words and a p90 of 72 (n=76, maximum 201). The skill's target of 150 and limit of 250 sit at about 2 and 3.5 times the p90. Our 7 PRs here have a median of 490. Replacement rows for repositories whose recent merged median is under 50 words (all 13 here; see `references/repos/<repo>.md`):
> | What breaks | 2 sentences, 30 words |
> | Security grounds (sec only) | 3 sentences, 70 words |
> | Cause and fix | 2 sentences, 30 words |
> | Verification | 1-2 sentences, 30 words, naming where it ran and the decisive result; traces stay in folds |
> | Whole visible text | target 60 words, limit 120 (190 with security grounds) |

**D2. D2.8 should be the default here, not an option.** For one-commit PRs, maintainers paste the commit message as the body (split-gpg [#123](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/123), pdf-converter [#63](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/63), [#65](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/65), [#66](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/66)). Replacement:
> **D2.8** For a one-commit PR, the body is the commit message, followed by one verification sentence, the issue line and the disclosure line. Don't write a second, different explanation.

**D3. D2.3 "Whether 4.3 is affected" adds nothing in single-branch repositories.** Section 2: one `main` serves all releases; only usb-proxy has `release4.3`. Replacement:
> ... Mention which releases the change reaches only when the repository keeps release branches (`references/repos/<repo>.md`). ...

**D4. The issue keyword must appear in the PR text.** andrewdavidwong explained twice that GitHub links and closes the issue only from the PR message, and only from the exact form `Fixes QubesOS/qubes-issues#N` (split-gpg2 [#16](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/16); u2f [#41](https://github.com/QubesOS/qubes-app-u2f/pull/41): remove "issue" from "Fixes issue ..."). Add to D2.1 item 5:
> Write the keyword exactly: `Fixes QubesOS/qubes-issues#N` (no colon, no "issue"), in the PR body as well as the commit.

**D5. D4 lacks the "not a security issue" sentence.** Human contributors state plainly when a bug in security code is not exploitable, and why (split-gpg [#54](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/54): "This was not a security issue, because the bug was client-side"; [#123](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/123)). Add to D4.1:
> For a `bug` item in security-relevant code, add one sentence saying why it has no security impact under the threat model, if a reviewer would otherwise wonder.

**D6. Agent tells to add to the D6 filter, row 10.** The family's agent-style PRs share patterns that no human PR here uses: a "Validation:" or "Tested with:" list of local commands (`python -m py_compile`, `git diff --check`), bold section labels ("**Motivation**", "**Changes**", "**Notes**"), "Happy to adjust", "This is a small ... PR", and remarks about the author's shell or OS. Replacement for row 10:
> | 10 | No filler hedges or puffery (should, might, appears, robust, comprehensive, ensure) without a reason; no lists of local commands run ("Validation:", `py_compile`, `git diff --check`), no bold section labels, no "Happy to adjust" (D1.5) |

### references/repos.md

**R1. The `.lint` paragraph needs one line**, because templates are opt-in:
> A repository runs these only if its `.gitlab-ci.yml` extends `.lint` or `.shellcheck`. None of the qubes-app-* repositories does (14 Dec 2026), so black and shellcheck are not CI gates there.

**R2. The usb-proxy row is incomplete.** Replacement:
> | qubes-app-linux-usb-proxy | `mypy --install-types --non-interactive --ignore-missing-imports --junit-xml mypy.xml qubesusbproxy`, builds, openQA (`gitlab-host-vm-openqa.yml`) | mypy; `qubesusbproxy/` is black `-l80` clean (not enforced) | 80 | `qubesusbproxy/tests.py` (`TC_30` dom0 unit, `TC_00`/`TC_20` integration) | 38.5 / 58.7 (norm since Dec 2024); `q-dev:` for extension changes; `release4.3` branch for R4.3 |

**R3. Add one row per family repository** pointing to `references/repos/<repo>.md`. The guides carry the exact commands (for example `./run-tests.sh --coverage`, `pylint splitgpg2`, `mypy --strict splitgpg2`; `python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t .`; `./run-tests.sh` with pytest-asyncio for u2f; `xvfb-run python3 -m coverage run -m unittest discover -v` for shutdown-idle; `shellcheck bin/yk-auth`).

### Confirmed, no change needed

`untrusted_` naming and validation at entry (C2.3; 761 identifiers), allow-lists over deny-lists, comments that explain why (C2.4; ben-grande on split-gpg2 [#33](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/33), DemiMarie on input-proxy [#32](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/32)), one problem per PR, signed commits (C5.4), no fixups (C5.2), testing on a real system (C4.4; pdf-converter [#37](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/37), u2f [#42](https://github.com/QubesOS/qubes-app-u2f/pull/42)), plain paragraphs without headings or bullets (D2.1; 0.3% and 3.6% in merged PRs), and the 60-character subject limit (C5.1; 5% over).

## 5 Sources

- Clones: `git clone --filter=blob:none https://github.com/QubesOS/<repo>.git`, default branch, 14 Dec 2026; shared CI templates from qubes-continuous-integration (47b178b862fb).
- Statistics: data/commit-stats.csv, data/commit-stats-norm.json, data/commits-window.csv, data/commit-body-refs.json, data/code-metrics.json, data/shellcheck-baseline.json, data/pr-stats.csv, data/prs-<repo>.csv, data/family-pr-stats.json, data/openqa-bot-usage.json, data/ci-local-runs.txt, data/classification.md; scripts in data/scripts/.
- PR dataset: collected with the GitHub API on 14 Dec 2026 (up to 200 most recently updated PRs per repository, with reviews, review threads and comments).
- Qubes coding style: https://doc.qubes-os.org/en/latest/developer/code/coding-style.html
