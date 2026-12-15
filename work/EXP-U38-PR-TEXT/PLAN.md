# Plan: PR title and body for qubes-manager, "Show text from other qubes as plain text"

Target: QubesOS/qubes-manager, new PR against `main` (`55a87fe7`). The code is finished and frozen: commit `f0808070`, tree `d9ac6b060d33fa877824d5f762662afb4c1da910`, shape-reviewed. This plan covers only the text. Author of the plan and the text: anthropic/claude-fable-5-2.

## Problem

The fix has no PR title or body, so it can't be posted. The text must show a maintainer in its first paragraph why this is a security issue, then what changes for users and how it was verified, in a repository whose own PR bodies have a median of 12 to 15 words and whose maintainers told us that AI-written text is hard to read.

## Facts and where each goes (V visible, F fold, P proof page only, X dropped)

| Fact | Place |
|---|---|
| A compromised UpdateVM, or a compromised qube that holds a backup, can make dom0 decode an SVG or PDF image of its choice | V, sentence 1 |
| It controls the template descriptions and the error text it sends to dom0 | V |
| Default install (UpdateVM is sys-firewall); the user selects a template, or a template operation, a backup or a restore fails, which the qube can cause | V |
| Shown on Qubes OS 4.3.2 with the official qubes-manager 4.3.25-1: SVG drawn in six of the seven places, PDF in the description, and an SVG from Qt SVG's own tests kills the Template Manager (SIGSEGV, Qt 6.8.3) | V |
| Code execution in dom0 was not attempted | V, one sentence |
| Cause: the dialogs show that text as Qt rich text. Fix: it is escaped, so it is shown as sent | V, two sentences |
| Visible change: such text keeps its line breaks and spaces; real template descriptions are one line and look the same | V |
| Live test: 4.3.25-1 rebuilt with this commit (the package of `main` needs 4.4), stand-in services in the two qubes, all seven places show text, normal use looks the same | V |
| Tests: four new tests, the markup cases fail on `main`; the Template Manager module can't be imported in CI, so the live run alone covers its three places | V |
| `release4.3` is affected; the cherry-pick has three small conflicts; the tested 4.3 patch is in the proof folder | V, one sentence |
| QubesOS/qubes-manager#451 (open, not ours) also adds `tests/test_restore.py` | V, one sentence |
| Run logs before and after, crash records, pixel comparison, unit tests, CI | F |
| The seven places as a table, the third run's log, mutations, CI on the 4.3 tag, package diff, versions of Xen, kernel and PyQt | P |
| CVE-2026-6210: the crash file "matches" Qt's advisory; the patch lane could not confirm that it is the advisory's test file | P |
| `test_restore.py` has no copyright line, like `test_firewall.py` | X, see decision 6 |
| Why the helper wraps the text in a `pre-wrap` span, why the failed operation appends | X: the commit message has it |

## Decisions, with options

1. Title. (A) The commit subject plus the tag: `Show text from other qubes as plain text [sec:mid]`. (B) A module prefix, as my brief suggests: `template manager, backup, restore: ...`. (C) A title that names the flaw: `Don't show text from other qubes as rich text [sec:mid]`. Choice: A. 84% of this repository's subjects are plain capitalized imperatives, its prefixes are single module names, and this commit touches three modules (repository guide, section 5); a PR title is the commit subject (description skill D2.1); our #485 and #486 there have this form. The tag stays `[sec:mid]`: all four grounds are filled from evidence, so `sec`; a user action is needed and no code execution was shown, so not `high`; a default install is affected and a qube's bytes crash a dom0 tool inside Qt's SVG code, so not `low`.

2. Shape of the body. (A) The commit body as it is, plus verification and trailer; 59% of this repository's PR bodies equal the commit body. (B) One grounds paragraph in the form of a QSB's Impact, two sentences of cause and fix in behaviour terms with the visible change, one verification paragraph, one screenshot pair, folds, trailer; the design reasons stay in the commit message. (C) Two sentences, "see the commit message" and the proof link. Trade-offs: A repeats 190 words that GitHub shows next to the PR, and its first paragraph has neither the precondition nor what was shown. C is closest to the maintainers' own security PRs (median 27 words) but breaks our standing rules: grounds readable from the description alone, a screenshot pair for GUI changes, traces folded in the body. Choice: B.

3. The four grounds. (A) All in the first paragraph, without a label. (B) A short "what breaks" paragraph, then a second paragraph labelled `Security grounds:` as in the skill's example. Choice: A, because the pre-judge reads "first paragraph" literally, and the first sentence already has the attacker as its subject.

4. The one example. (A) The full-screen pair of the template description, official and patched package (both captures looked at: a magenta "SVG decoded in dom0" image before, the tag as text after). (B) A three-row table of places. Choice: A. marmarta asks for a screenshot in GUI PRs (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366); the table of all seven places is on the proof page.

5. Folds. (A) All ten blocks of the proof's `traces.md`, about 50 KB. (B) Six folds, about 36 KB: the full run log before, the full run log after, dom0's crash records, the pixel comparison of every screen, the unit tests on `main`, with the fix and with it reverted, and the CI jobs on `main` and with the fix. (C) Excerpts of the logs by purpose, about 30 KB. Trade-off: marmarek's merge commits copy the PR description (24 of 53 merges here since 2025), so every fold lands in signed history, and no human PR here uses folds. The user's standing rule still asks for the traces of the before run, the after run, the regression check and the tests in the body. Choice: B, the runs the visible text relies on, complete; the rest stays behind the one proof link.

6. Sentences I leave out, each a question for the critics. The copyright line: the patch council asked for one line in the PR text; I drop it, because it is neither symptom, cause, verification nor a limit on the merge, and `test_firewall.py` was merged without one. The CVE number: it stays on the proof page, where its careful wording has room. The Debian build that was not run: CI builds it. "Official package again": one clause in the verification paragraph, its log on the proof page.

7. Person and trailer. `I` only for what was not attempted; "Tested on ..." as in merged #482. No `Fixes` line: no issue exists (searched both repositories, all states, 14 Dec 21:22 UTC). Then `Models used:` from the transcripts (finding Claude Opus 5.5, verification Gemini 4 Neon and Gemini 4 Carbon, patch Claude Fable 5.2, review GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text Claude Fable 5.2) and `Written with AI assistance.` last.

## Evidence for the maintainers' preference

- "this is AI assisted, but perfectly concise" on a 68-word description (https://github.com/QubesOS/qubes-manager/pull/470); "please do write as a person, the AI-written stuff is hard to read" on ours (https://github.com/QubesOS/qubes-manager/pull/484). Both speak for B over A and for a short visible text.
- Merged #482, AI-assisted: one paragraph of cause and fix, then "Tested in dom0 (qubes-manager 4.3.24, Qt 6.8.3)" with before and after (https://github.com/QubesOS/qubes-manager/pull/482).
- QSB-118's Impact: attacker, user action, effect on dom0, in one conditional sentence (https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-118-2026.txt).
- A deliberate look change needs new openQA reference screenshots (https://github.com/QubesOS/qubes-manager/pull/412), so the text says what looks the same.

## Choice after the council

Round 1 (plan): GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon blocked (12 points); the Claude Opus 5.5 critic returned an empty file. Answers in `round-1/RESPONSES.md`. The choice:

1. Title A: `Show text from other qubes as plain text [sec:mid]`. All three critics chose it.
2. Body B, tightened: a grounds paragraph that splits the two roles (the UpdateVM supplies template descriptions and failed-operation output, the backup qube supplies backup and restore errors), a first sentence with a short subject, the observed run named by dialog, no Qt version; a fix paragraph that matches the code (six places escaped, the failed template operation keeps plain text and appends its red line, the fetch-failure box no longer relies on the format guess); a verification paragraph with `I tested`, the rebuilt 4.3.25-1 package in one clause, the regression result stated by what was compared, one untested item (the Template Manager has no unit test, CI doesn't install `qui`), one clause on `release4.3`, the #451 overlap as a fact; then the proof link.
3. Grounds A: first paragraph, no label.
4. Screenshot A as the two separate 1280x800 whole-screen captures from the `raw/8362b48d.../` permalink, one caption line under each.
5. Folds: every block of the published traces plus the pixel comparison (the regression evidence), eleven folds in plain-word summaries without `'s` or `arm` labels, raw-log links in each, the CI job summaries linking their log folders instead of "Made from the logs in this folder". One line above the folds says that the logs call the three runs arm 1, 2 and 3. The body stays under 65,536 characters.
6. Left out as planned: the copyright line, the CVE number and the Debian build note (proof page only), the empty-output case.
7. `I` for the limitation and the run, no `Fixes` line, `Models used:` from the transcripts of all lanes and both councils with `by` in every step: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 (this plan) and Claude Fable 5.1 (the body, after the writer gate moved the lane). Checked again after the last text round.

The writer of the text is anthropic/claude-fable-5-1 (Fable 5.2 access is constrained; the orchestrator's writer gate chose Fable 5.1, the lane's family.note records it).

## Round 2 and the revision (15 Dec, Claude Opus 5.5)

Round 2 (prose) had two valid critiques, Claude Opus 5.5 and GPT 6.3 Astra, both blocking; the Gemini 4 Neon critic stopped with the Fable 5.1 session and left no answer. The writer gate then moved the lane to Claude Opus 5.5, which answered every point in `round-2/RESPONSES.md` and wrote the visible text again from the fact list: the opening claims only an image of the qube's choice, each role gets its own sentence, "can attempt to exploit bugs in the SVG and PDF code of Qt" carries the security meaning, the verification names the virtual machine, and the backport sentence claims nothing the proof page lacks. The folds gained the run commands, recovered from the published scripts and logs, and lost the KSM host line. The title and the round-1 choices stand.

## Final choice after round 5 (15 Dec, Claude Opus 5.5)

Rounds 3 and 4 fixed the remaining precision points (what run 3 repeated, the stand-in scope, "both tools", PDF credited only to a description, the user action as the precondition). Round 4 was clean, and round 5 checked the text after the non-blocking changes and was clean too (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; 0 blocking). The text that goes out is the round-5 artifact: title `Show text from other qubes as plain text [sec:mid]`, body `body.md` (sha256 1ea453cc...). The title and the round-1 choices 1A, 2B, 3A and 4A stand.
