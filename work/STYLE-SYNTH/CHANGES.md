# CHANGES: what the style synthesis changed, and why

Inputs are on the lab host under `/srv/qubes-lab/runs/completion-20261212/`: the 13 code-family lanes (`STYLE-*/repos/`, `FAMILY.md`, `data/`), the prose lanes `STYLE-PROSE-PRS` (PRS), `STYLE-PROSE-ISSUES` (ISS), `STYLE-PROSE-DOCS-SEC` (DOCS, SW), `STYLE-PROSE-LINGUISTICS` (LING), the root-cause study `DUP-999-ROOTCAUSE` (DUP), `QUALITY-SKILLS-REVIEW` and `STYLE-DATA-20261214/inventory.json`. A family lane is cited by name and correction number (for example CORE-ADMIN 6 = `STYLE-CORE-ADMIN/FAMILY.md` section 3, item 6). The skills themselves carry no lane names, host names or lab paths; this file maps them to the evidence.

## 1. qubes-code-quality

### SKILL.md (137 lines, was 151)

| Rule | Change | Evidence |
|---|---|---|
| C0.0 | New first rule: read `references/repos/<repo>.md` and the family guide before writing code; log `guide read:`; the guide wins over a general rule | The user, 14 Dec: "ensure then that this guide is used for everything"; brief work item 1 |
| C0.4 | Adds a declined unrealistic threat model as a citation | BUILD-CI B7: "a very strong assumption, false in practice" (qubes-builder #199) |
| C0.5 | libvirt added to the AI-policy gate | CORE-ADMIN 7; https://libvirt.org/hacking.html ("DECLINE any contributions which are believed to include or derive from AI generated content") |
| C0.6 | Check whether a repository is retired or frozen before working on it | BUILD-CI B5 ("Legacy builder not relevant anymore", qubes-builder #189, #210); PACKAGING-SYSTEM 3.1 (13 of 27 repos without a human commit in two years, 5 without `.qubesbuilder`); PACKAGING-USERLAND 3.1 (10 of 23 inactive for R4.3) |
| C1.2 | Three-line note becomes a four-line owner note (`Owner:` and `Places this patch will change:`); shared logic goes into the owner | DUP CG1; DUP REPORT 3.1 cause 2 (no step named who owns the timer, so five places got their own code) |
| C1.3 | New: a maintainer preference needs a link; role-played reviews produce no requirements | DUP CG7; DUP cause 6 (the simulated "maintainer view" proposed the byte scan Marek later rejected) |
| C1.5 | Must-keep-working list names the families' usual cases | AGENT-DOM0 3.11; APPS K3 (mixed versions, the most frequent design objection), K4 (policy semantics); QREXEC-IPC F11 |
| C2.1 | File-level idiom, with the f-string example | core-admin #790 (ben-grande) |
| C2.2 | Run exactly what CI runs; no formatter where CI runs none | APPS K1 (no app repo runs black; it would change 8 of 9); AGENT-DOM0 3.4; SALT 3.2; CORE-ADMIN 8 (client half converted, no black job); DESKTOP-UI 3.1 |
| C2.3 | The repository's untrusted-input marker and its validators | WINDOWS 3.2 (`untrusted` camelCase); QREXEC-IPC F9; AGENT-DOM0 3.12; CORE-ADMIN 10; DESKTOP-UI 3.3 |
| C2.5 | Errors in the repository's layer (`qubes.exc`, `qubesadmin.exc`, Salt, installer frameworks) | SALT 3.3; INSTALLER 4.2; CORE-ADMIN 9 |
| C2.6 | `static inline` helpers in headers are fine where the repo has them; Windows keeps each file's line endings | APPS K2; GUI 3.2.2; WINDOWS 3.1; QREXEC-IPC F10 (8 CRLF and 10 LF files under `windows/` in vchan-xen) |
| C2.7 | New: Rust | GUI 3.2.1; TOOLS-MISC 3.2 |
| C2.8 | New: versions and changelogs are the maintainer's | CORE-ADMIN 13 (72 of 73 version commits by Marek); AGENT-DOM0 3.7 (all 67); APPS K5; INSTALLER 4.4; PACKAGING-SYSTEM 3.3; PRS section 4 ("please don't bump version in a PR", linux-utils #75) |
| C3.7 | New hard rule: one place per idea, counts in the note, #999 as counterexample, checked by the shape review and `--kind shape` | Marek, status room 14 Dec 11:42: "the amount of duplication in" #999; DUP REPORT 1.1-1.4 (fragment written twice, expiry test six times, six loops where `main` has one; at the current head two earliest-expiry functions, one timer cancelled from five places, 453 test lines; 589 added lines against the 44 of the original feature); `work/pr999.diff` read for this lane |
| C3.8 | New: four-way triage of review findings with shortstat | DUP CG4; DUP cause 1 (+180 before the first review, +598 after the reviews) |
| C4.1 | Repositories without unit tests, `qubes.tests.extra`, core-admin integration tests | BUILD-CI B4 (15 of 18 without unit tests); INSTALLER 4.3 (none of 7); APPS K6; AGENT-DOM0 3.9; PACKAGING-SYSTEM 3.2 |
| C4.3 | New: tests in the module's own fixtures, one per behaviour, 3:1 limit once over 60 lines | DUP CG5; DUP 1.2 (a new 64-line store fixture instead of `TestVM`/`TestQubesDB`); DUP E1 calibration (test-ratio fails 5 of our 15 largest PRs, 2 of 15 maintainer PRs) |
| C4.4 | Keep-in-step list per family; lab host names removed from the skill | SALT 3.4; WINDOWS 3.3; QREXEC-IPC F12; GUI 3.3; CORE-ADMIN 12 (a client option without its manpage fails the package build) |
| C4.5 | Use the desktop tools' wrappers instead of Mock | DESKTOP-UI 3.4 ("Do not use Mock.", desktop-linux-manager #300) |
| C4.6 | Answer linked openQA failures | AGENT-DOM0 3.10; PRS 2.3 |
| C4.7 | Tests-first split only when a maintainer asks | AGENT-DOM0 3.8; APPS K7; DESKTOP-UI 3.5 (0 of 1,152 maintainer comments ask for it); CORE-ADMIN 15; QREXEC-IPC F15 (each commit builds on its own). See section 4, item 1 |
| C5.1 | Subject, prefix and case from the repository's guide, checked by `--kind commit-msg`; `Fixes QubesOS/qubes-issues#N` for the notifier; no bare `#N` | AGENT-DOM0 3.5, 3.6; CORE-ADMIN 5; QREXEC-IPC F13; GUI 3.2.5; APPS K8; BUILD-CI A4, B1, B2; SALT 3.5; INSTALLER 4.5; LING section 6 (our subjects 54.5 characters median against 36; prefix 83% against 34%) |
| C5.2 | Squash review fixes into the commit they fix and force-push once | GUI 3.2.4 ("BTW, I prefer amending commit with such fix + force-push", gui-agent-linux #259); CORE-ADMIN 6 (core-admin #790, client #499); QREXEC-IPC F14; PRS 1.6 (review fix-up commits kept in 6 of 4,778 merged PRs). See section 4, item 2 |
| C5.3 | "No Co-authored-by for a tool or model" (was: no sisyphus trailer) | The user, 14 Dec |
| C5.4 | The judge pushes only the tree the shape review recorded | DUP P2; DUP cause 3 (no head of #999 was reviewed before it was pushed) |
| C5.5 | New: shape review, five questions, other model family, failed review counts as not done | DUP P1, P5, P6 |
| C6.2-C6.4 | Clock (24 h, 1 h for a question), do only what was asked, a "too much" revision must not grow | DUP RV1-RV3; DUP 3.1 cause 5 (pushes 14.5 and 6 minutes after review; the answer to "duplicates code" added 55 lines) |
| Section 9 | Final check rebuilt around the guide, duplication counts, triage, the shape review and the checker | DUP E1, E2, E4 |
| Section 10 | Lane IDs and lab paths replaced by neutral source keys | Brief constraint: no internal IDs in the skills |

### references/

- `repos.md`: replaced by an index of all 162 repositories (family, languages, test and lint commands, guide link) plus the shared CI paragraph. The old hand table had 21 rows and wrong cells: core-admin "47 / 62; prefix in half" counted AI-assisted commits (CORE-ADMIN 16), the client row implied ruff runs (CORE-ADMIN 17), qubes-anaconda-addon had the wrong line length (INSTALLER 4.1), Salt, Windows and gui-daemon rows were wrong (SALT 3.1, WINDOWS 3.4, GUI 3.1), and core-agent-linux "Line length 80" isn't enforced (AGENT-DOM0 3.13).
- `repos/<repo>.md`: 162 guides in one format: a header table (family, languages, test, lint, reuse, fixtures), then the nine sections every lane used. 158 come from the family lanes (header facts collected from each guide's sections 2-3; reference-style links inlined; lane data paths dropped from the Sources sections; "target/limit" wording turned into reference sizes). The 4 documentation repositories (qubes-doc, qubesos.github.io, qubes-posts, qubes-secpack) had no code lane, so their guides were written here from their CI files, layout and history, the PR data and the docs study. Line counts: 158 under 120, qubes-core-admin 127 (its helper list and the #999 counterexample).
- `families/<family>.md`: 14 guides (13 from the lanes' shared-practice sections, with a repository table; `docs.md` new). The proposed corrections in the lanes' FAMILY.md files went into SKILL.md (table above) instead.

## 2. qubes-description-quality

### SKILL.md (159 lines, was 194)

| Rule | Change | Evidence |
|---|---|---|
| Section 0 | Adds Ben's quote, the 41% body-equals-commit figure, and that sizes are reference data | PRS 1 and 2.1; core-admin #905; the user, 14 Dec ("word count not a very good way to judge text") |
| D0 | Calibrated on the profile: W4, W7, W10 reversed (the fault is their absence); W5, S9 narrowed; W2, W8, S1, S3, S10 softened; W1, W6, S2, S4-S6, S11, T1-T7 sharpened; W11 (identifier density) and W12 (possessive chains) added | LING RULES.md table and LINGUISTICS.md (783,025 maintainer words against 89,722 of ours; for example modals 25.8 against 4.8 per 1,000 words, sentences with 3+ code spans 0.9 against 14.7, semicolons 0.43 against 6.3) |
| D1.1 | Text written after the shape review, from the final diff and the proof README | DUP PR6 |
| D1.6 | Calibrate against the repository's row (printed by the checker) | PRS 2.2 |
| D2.1 | One-commit PR = commit message plus one verification sentence; short plain lists allowed; `Requires:` lines; PR title = commit subject plus tag; model line kept as installed | PRS 1.2 (41%); QREXEC-IPC F4 (52 of 79), F5 (71 of 79 titles equal the subject); AGENT-DOM0 3.3; APPS D2; CORE-ADMIN 2 (companion links in 38-58%), 4; DESKTOP-UI 3.8; the user's model-disclosure rule and Marek on desktop-linux-manager #338 |
| D2.2 | Per-repository reference sizes replace the fixed table | PRS 2.2 and `repo_stats.json`; the user's rule on length |
| D2.3 | Release clause only where branches exist; the issue line belongs in the PR text | PRS E.2 (4% of PRs mention a release branch); BUILD-CI A3; APPS D3, D4 (andrewdavidwong: GitHub links and closes only from the PR text); DESKTOP-UI 3.9 |
| D2.5 | Bans "Validation:" lists of local commands | APPS D6 |
| D2.6 | Folds after the visible text; folds land in signed history where merges copy the body | DESKTOP-UI 3.11 (79 of 163 recent merges); CORE-ADMIN 3; QREXEC-IPC F6 |
| D2.9 | Regenerate, don't append | DUP PR2 (#999's body grew 140, 368, 448 visible words through edits) |
| D2.10 | New: documentation PRs | DOCS-SEC PROPOSED-CHANGES 3; DOCS section 9 (median 7.5 words) |
| D3.1-D3.9 | Issue rules from the tracker data: read the introducing commit, support to the forum, an issue with a PR is a pointer, template headings only, no `component:` prefix in titles, typical sizes instead of limits, steps from something the reader can create, sourced design claims, answering asks | ISS sections 1-6 (93 of 471 closed human issues not planned; prefixes 10% human, 58% ours; extra headings 9% against 26%; summary median 36 words against our 76); DUP PR5 |
| D4.1-D4.5 | Security grounds in the QSB's own form; what isn't `sec` in the project's words; severity carried by effect and limits; priority signals | SW sections 2-5 (attacker named in the first two sentences of 7 of our 20 security issues; "malicious" 0.11 against 1.98 per 1,000 words; no "critical" or "severe" in 42,951 words of QSBs); ISS sections 5 and 7 (92% keep `P: default`) |
| D5.1-D5.5 | Answer in the thread, one reply per comment; parenthesised model disclosure on comments; "Done" answers a small request; no account of other fixes; no unsolicited reviews or bumps | PRS 5 (approved replies median 13 words; ours 76); Ben on desktop-linux-manager #338; DUP RV5; the user's model-disclosure rule |
| D6 | Run `style_check.py` first; rows updated (model line, title forms, D0 including what we leave out); the visible word count is information | The user's rule on length; DUP E1 |

### references/

- `prs-qubes.md` (new): PRS.md, with the per-repository table of 56 repositories turned into reference sizes (typical/long), the rest at 70/100, and lane data paths removed.
- `issues-qubes.md` (new): ISSUES.md, with its word limits restated as the human medians and percentiles they came from.
- `doc-style.md` (new): DOCS.md. `security-writing.md` (new): SECURITY-WRITING.md.
- `linguistics.md` (new): LINGUISTICS.md plus the calibrated D0 table from RULES.md.
- `examples.md`: rebuilt from real human texts (PRs, a commit message, security sentences, issues, replies, short quotes with links), two of ours rewritten with the model line, and counterexamples in the maintainers' words.
- `templates.md`: the per-heading limits became the human medians and percentiles; the model line is named.

## 3. tools/style_check.py (inside the description skill)

Objective rules (FAIL, exit 1): a `<summary>` in every `<details>` and balanced folds; on QubesOS, Whonix and Kicksecure the last line is `Written with AI assistance.` (issues and PRs) or `Written with AI assistance (<steps and models>).` with a model named (comments and replies); the `Models used: <step> by <model>, ...` line on every issue and PR, right before the disclosure; model names nowhere else; no unfilled `<model>` placeholders; the `[kind:priority]` title tag; internal vocabulary anywhere, folds included (lab qube names `e2e-<lane>-`, lane and audit IDs, run IDs with a date, lab host names, instance IDs, internal paths, our tool names, process words, "nested lab" and KSM outside a timing or memory sentence, public IPv4 addresses, and a private denylist file); security grounds (attacker, control, boundary, shown) in the first lines of a `sec` item; headings in a QubesOS PR body; exactly the template headings on qubes-issues; bold-label list items, em and en dashes, emojis; commit subjects above the repository's limit, with a final period, with a title tag, or without a blank second line; a `Co-authored-by` naming a tool or model; a bare `#N` issue reference in a QubesOS repository; `Signed-off-by` in an anonymous mail patch. With `--kind shape`: `test-ratio` (unless `--tests-requested`) and `review-gap` under 24 h (unless `--speed-requested`).

Warnings (one sentence each): the first sentence names code; uncommon or unused subject prefixes and case; `Fixes:` with a colon; body lines over 72; `size`, `prod-copy`, `test-copy`, `same-stmt`, `old-tests`, `private` from the shape check; and every finding of the linguistic detectors (code, construction, span, rewrite).

Information: the visible word count beside the repository's median, p75, p90 and reference sizes; subject length beside the repository's; the tree hash for the shape review.

Changes against `shape_check.py`: `words` is information instead of a FAIL (the user's rule); headings outside folds remain a FAIL as a structural rule; the branch is read from a local checkout (`git diff` against the merge base, head files from `git show`), so it runs without GitHub credentials; `--last-review` or `--pr` supply the review time. `dupdetect.py` is reused unchanged.

Tests: `tools/test_style_check.py`, 51 tests; `tools/TEST-OUTPUT.txt` has the runs (50 passed and 1 skipped without spaCy; 51 passed with spaCy; the vendored detector tests 175 passed) and a mutation check in which turning off each of nine rules makes 1 to 14 tests fail.

## 4. Where the data contradicts a standing rule (for the user to decide)

1. **Tests-first commit split.** AGENTS.md rule 5 (both copies) asks to "split baseline-passing tests into commit 1 and the fix plus failing-before tests into commit 2 when adding substantial test coverage". Only one reviewer asked for it, on our core-admin #1006; none of 1,152 maintainer comments in the desktop family asks for it, and most fixes carry their test in the same commit (AGENT-DOM0 3.8, APPS K7, DESKTOP-UI 3.5, CORE-ADMIN 15). The skill now says: split only when a maintainer asks (C4.7). Proposed: the same words in rule 5.
2. **Revisions on top vs squash.** REVIEW-RULES.md step 2 says "prepare ONE revision on top of the branch (no force-push unless the maintainer asked ...)". Maintainers of repositories that merge every commit as written ask for amended, force-pushed commits (gui-agent-linux #259, core-admin #790, client #499, linux-utils #152; review fix-up commits survive in 6 of 4,778 merged PRs). The skill now says squash and force-push once (C5.2); the 24-hour wait and "one considered revision" stay. Proposed: replace "on top of the branch (no force-push unless ...)" with "squashed into the commits it fixes, force-pushed once".
3. **Disclosure wording.** AGENTS.md rule 7 and `qubes-maintainer-review` 0b.1 and its "Describe current branch state" bullet still say every comment ends `Written with AI assistance.` and never name models. The user's later rule (models disclosed for every step) is what the skill and the checker enforce. Proposed edits are in section 5.
4. **`component:` prefixes in issue titles.** AGENTS.md 7b gives `qrexec-daemon: exits on a 4.5 KB service argument [bug:low]` as the model and says the title "keeps the repo's usual `<component>: summary` style". On qubes-issues the usual style has no prefix (10% of human titles, 14% of the team's, 58% of ours); maintainers set the `C:` label (ISS section 3). D3.3 now says no prefix on qubes-issues titles; PR titles keep the commit-subject style. Proposed: an issue example without a prefix.
5. **Folded traces (decision kept).** No human PR in 4,630 uses folds, and in the desktop repositories 79 of 163 recent merge commits copy the PR body, folds included, into signed history (DESKTOP-UI 3.11). The skill keeps the full traces folded and places them after the visible text. Open for the user: whether repositories that copy the body into merges should get shorter folds with the full logs linked.
6. **The 24-hour wait is ours, not the project's habit (kept).** Maintainers and regular contributors reply within 24 hours in 71-72% of cases (PRS 5), and 7 of 15 maintainer PRs would fail `review-gap` (DUP E1). The rule answers palainp's request for distance and stays; noted so nobody relaxes it from the data.
7. **Length wording in rule files.** CLARITY-RULES.md ("its budgets decide what stays visible") and PROOF-RULES.md ("the visible text stays within budget") still treat length as a gate, against the user's rule. WIRING.md section 5 gives replacement lines.
8. **Two AGENTS.md copies disagree on the prose model (not a data finding).** The lane copy says prose moved to Fable 5.2 after the blind comparison; the global copy, `clear-human-communication` (its delegation paragraph) and the judge README ("submitted prose ... must be Opus's") still say Opus 5.5. The skills name no prose model; one wording needs choosing.

## 5. Proposed small edits to the other skills (not applied)

- `qubes-maintainer-review` 0b.1: replace "End every PR body, issue, and comment written with AI help with `Written with AI assistance.`" with "End every PR body and issue with the `Models used: ...` line and then `Written with AI assistance.`, and every comment with `Written with AI assistance (<steps and models>).` (the user, 14 Dec)."
- `qubes-maintainer-review`, bullet "Describe current branch state": replace "never narrate internal AI review loops or name AI models (...). Keep the AI disclosure to the single required line `Written with AI assistance.` at the end." with "never narrate internal AI review loops; models are named only in the `Models used:` line and the disclosure (`qubes-description-quality` D2.1)."
- `clear-human-communication`, the final sentence check: add "Then run `qubes-description-quality/tools/style_check.py`; its D0 warnings name the construction and a rewrite."

## 6. Coverage and gaps

- All 162 inventory repositories have a guide and an index row. Thin data is stated in the guides: seven app repositories use whole-history figures, disk-password-gui and gnome-software-plugin have too little review history, 16 repositories have no PRs (the checker uses project-wide sizes), and 15 userland repositories had no commits in the two-year window.
- The four documentation guides rest on this lane's reading of their repositories and the PR data, not on a family lane.
- The linguistic detectors need spaCy; without it the checker runs the objective rules and says the detectors were skipped.
- The shape check's `--pr` mode (GitHub API) was not exercised in the tests; `--last-review` was.
