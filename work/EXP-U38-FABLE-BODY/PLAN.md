# Plan: title and description of the new PR "Show text from other qubes as plain text" (QubesOS/qubes-manager)

Text author: Claude Fable 5.2, lane EXP-U38-FABLE-BODY. The code is settled and must not change: one commit `f0808070` on `main` `55a87fe7`, tree `d9ac6b06` (lane EXP-U38-FABLE-PATCH; its council ended with a clean shape round on this tree). This plan is only about the title and the description that a judge posts with that commit. Inputs: `facts-for-pr-text.md` (the patch lane's fact list), the patch file with the commit message, and `proof-README.md`, the published proof page (tracker commit `8362b48d`; the page, its logs and its captures answer 200 today and equal the lane's copies). No issue exists, so there is no `Fixes` line.

## Problem

The commit has no PR title and no description, so the pre-judge held it. The text has to tell a qubes-manager maintainer on what grounds this is a security fix, what users will see differently and how it was verified, in a repository whose own descriptions have a median of 15 visible words.

## What the reader needs, in this order

1. What a compromised qube can do to dom0 through these tools: attacker, what they control, boundary, precondition, what was shown and what was not tried, before any code name.
2. What the change does in behaviour terms, and its one visible side effect.
3. Where it ran, the result, what did not run, one proof link.
4. One full-screen before/after capture pair, because this is a GUI change.

## Where each fact goes (V visible, F folded, P proof page only, X dropped)

- V: the four grounds (paragraph 1). V: the text is escaped; it now keeps its line breaks and spaces. V: tested on Qubes OS 4.3.2 with `qubes-manager-4.3.25-1` rebuilt with this commit, because `main` needs 4.4 packages; the result with the patched package; normal use looks the same; the new tests fail without the fix; the Template Manager has no unit test. V: open PR #451 also adds `tests/test_restore.py`.
- F, each cut from a published log and starting with a link to it: the package installed for each run; the driver log of the official package, of the patched one and of the official one again; dom0's two crash records; the pixel comparison of every capture (normal use); the new tests on `main` and with the fix; the CI job summaries on Fedora 44 and 41.
- P: the per-place table with pixel counts ("six of the seven places"), mutation runs, the Fedora 41 unit runs, the package difference, the stand-in services, the Debian build that was not done, the cherry-pick patch for `v4.3.25-1`.
- X: how the bug was found, the verifier's first patch, lab details, and the missing copyright line of the new test file (it has the form of `test_firewall.py`, merged in October).

## Options for the description

A. The commit body, with a grounds paragraph before it and a verification paragraph after it (D2.1 allows the commit body for a one-commit PR).
   - For: no second explanation of the mechanism to keep in sync; 59% of this repository's PRs repeat the commit body.
   - Against: the commit body opens with the same sentence as the grounds, so the reader gets it twice; Qt's format guessing and the constant first line of one box are on the Commits tab already; about 400 visible words.
B. Three short paragraphs, one capture pair, the folds, the trailer: (1) the grounds in the form of a QSB's Impact; (2) the fix and the visible change; (3) verification. The mechanism stays in the commit message.
   - For: each fact once, grounds first, about 250 visible words.
   - Against: still above the repository's reference (60 typical, 100 long).
C. B without the verification detail: the grounds paragraph, one sentence on the fix, "Tested on Qubes OS 4.3.2:" with the proof link, the captures, the folds, the trailer. About 130 words.
   - For: closest to the repository (the AI-assisted description marmarta praised had 68 words).
   - Against: it drops the visible behaviour change, the fact that the tested package is the 4.3.25 cherry-pick and the missing Template Manager unit test, which D2.3 asks for.

## What the maintainers would prefer

- Short texts: 165 merged PRs, median 12 visible words, p90 57; "this is AI assisted, but perfectly concise" on 68 words (https://github.com/QubesOS/qubes-manager/pull/470); "please do write as a person, the AI-written stuff is hard to read" (https://github.com/QubesOS/qubes-manager/pull/484).
- Proof that it runs: "Have you tested this?" (https://github.com/QubesOS/qubes-manager/pull/451); "please test them on an actual Qubes OS machine. For GUI pull requests, put a screenshot" (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366).
- Security relevance in one sentence that names who controls the input (https://github.com/QubesOS/qubes-linux-utils/pull/65), severity carried by the effect and its limits, as in QSBs (`security-writing.md`, sections 2 and 4).
- The user's rules of 14 Dec: the grounds in the first lines, full traces folded, the model line.

So B, cut towards C wherever a sentence isn't one of the facts D2.3 asks for.

## Title

T1. "Show text from other qubes as plain text [sec:mid]": the commit subject plus the tag (D2.1, D6 row 11). 84% of this repository's subjects are plain capitalized sentences, and the subject can't change without changing the commit.
T2. "template manager, backup, restore: show text from other qubes as plain text [sec:mid]": the `<component>: <summary>` form the lane brief names. The change spans three tools, the repository's prefixes are single module names, and the title would differ from the commit subject.
T3. A flaw-style title such as "Don't decode images from other qubes in dom0 dialogs [sec:mid]": names the flaw as a QSB title does, but differs from the commit subject and from the repository's habit.
Preferred: T1.

## Decisions inside B for the council to check

1. First sentence: "A compromised UpdateVM, or a compromised qube that holds a backup, can make dom0 decode an image of its choice with Qt's SVG and PDF plugins." It claims SVG and PDF only, which is what the captures show.
2. Kind and priority `[sec:mid]`, as the finder and the verifier proposed; the pre-judge decides. The kind rests on the decode path: a less trusted qube's bytes are parsed by Qt SVG and Qt PDF in dom0, which the captures show. The crash alone would be a denial of service: `qt-advisory-CVE-2026-6210.txt` gives "application crash (denial of service)" as the result of the bug that matches the crash input. Mid, because it works on a default install but needs a compromised UpdateVM or backup qube, and code execution was not tried.
3. The crash gets one sentence with the advisory: the input is from Qt SVG's own tests; the advisory describes such a crash and names 6.8.8 as the fixed version; dom0 has 6.8.3. The text says "describes such a crash", not "is the CVE's test file", because the advisory's patch link could not be opened. Out or in?
4. No "six of the seven places" in the visible text: "dom0 drew that qube's SVG and PDF images"; the table per place is on the proof page.
5. The limit of the claim is one sentence: "I didn't try to run code in dom0 through this." The one untested item is the Template Manager's missing unit test (the CI job can't import `qvm_template_gui`, which needs `qui`); the 4.3.25 cherry-pick is stated as where it ran.
6. One sentence names #451, as qubes-maintainer-review 0b.3 asks for an overlap; nothing about the copyright line.
7. First person for our own actions ("I tested", "I didn't try"), no "we" (W10).
8. Captures: the two whole-screen captures of the Template Manager description (official package, patched package) from the proof folder, one line under each (D2.7). No second pair.
9. Folds as listed above, eight in all, about 55,000 characters; the body stays under 65,536. No mutation runs and no package difference in the body; the last fold links their logs.
10. Model line: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch and testing by Claude Fable 5.2, review by the critics of the patch council and of this one (GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 so far), text by Claude Fable 5.2. Compiled from the records when the last round is in.

## Checks

`style-check --kind pr-body --repo QubesOS/qubes-manager --title "<title>"`: no FAIL, one sentence per WARN. D6 rows 1 to 14. Every number and result in the text is on the proof page or in a fold cut from its logs. Prose rounds until `RESULT: clean`; the queued body and title are byte for byte the last round's artifacts.

## Decision after round 5, the arbiter round (15 Dec, Claude Opus 5.5, attempt 5)

RESULT clean: GPT 6.3 Astra and Gemini 4 Neon had no blocking point and both answered "ready after the non-blocking changes"; Gemini 4 Carbon timed out again. On each disputed point both arbiters took the same side: the author's on the exact pixel comparison and on saying why `qui` matters, Neon's on condensing the verification paragraphs. Followed, as qubes-submission-council asks: paragraphs 3 to 6 are now two, paragraph 1 says the PDF image came from the UpdateVM only, the normal-use comparison is limited to normal use, and fold 7 says that the tests and the screenshot test shared one `enter.sh`. Because the posted text has to be exactly the last round's artifact, round 6 judges the final title and body, limited to whether these changes were applied correctly and introduced nothing new. `round-5/RESPONSES.md` answers every point.

## Decision after round 4 (15 Dec, Claude Opus 5.5 on the resumed lane, attempt 5)

GPT 6.3 Astra blocked on one sentence: the visible text said the `.gitlab-ci.yml` commands ran, while the CI fold says the container commands differ in a few options. Decided: "I also ran the equivalent of the three `.gitlab-ci.yml` jobs", and the fold title "CI checks in Fedora 44 and Fedora 41 containers". Gemini 4 Neon had no blocking point; Gemini 4 Carbon timed out without an answer. Before the round, two claims of the pixel fold were corrected against the published captures (the failed-refresh box keeps its size and sits 9 pixels lower; the official crash capture is an empty desktop). Also taken: the four grounds keep a "showed" sentence without the ambiguous "this", the cherry-pick in three short sentences, the openQA inference after the pixel evidence, `enter.sh` building UI and resource files, no stacked parentheticals in fold 1. Kept: option B, T1, `[sec:mid]`, "identical pixels" rather than "matched". `round-4/RESPONSES.md` answers every point. Round 4 was the fourth round, so round 5 is the arbiter round on the final text.

## Decision after round 3 (15 Dec, Claude Opus 5.5)

All three valid critics (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Fable 5.2 critic only got 503 errors) kept option B, T1 and `[sec:mid]`, and blocked on one subject: the fold notes named scripts as if they were the recorded commands. Decided: each note says what the published script does, what the log records, and where no published record exists (run command lines, the full `--qf` string, the comparison command, how the `main` CI runs started). Also: the four grounds all in paragraph 1, the behaviour change right after them, the test sentences cut to the outcome, no inanimate `'s`, no "proof folder". `round-3/RESPONSES.md` answers every point.

## Decision after round 2 (15 Dec, Claude Opus 5.5 on the resumed lane; Fable 5.2 and 5.1 unavailable at the writer gate)

All three critics kept option B, title T1 and `[sec:mid]`; `round-2/RESPONSES.md` answers every point. Kept: grounds, what was shown, behaviour change, verification, regression checks, tests, the proof link, #451, one capture pair, seven folds. Fixed: no cherry-pick conflict claim (the proof page says "the same added and removed lines"); CI counts per tree (422 passed on `main`, 430 with the fix); the folds name the published scripts that started each run; local container runs are called that; the D0 points (no colon frame, indefinite test images, test system named once, "the three tools"). Qube names are plain, because backticks make `style-check` read sentence 1 as code. The council runs with `SENPI_NO_FALLBACK=1`, so a critic that declines fails and the spare critic runs, instead of the refusal fallback answering as another model, possibly the author's.

## Decision after round 1 (15 Dec, Claude Fable 5.1 on the resumed lane)

All three critics chose option B cut toward C, title T1 and the tag `[sec:mid]`; `round-1/RESPONSES.md` answers every point. Decided: B cut toward C. Paragraph 1 carries the four grounds with the effect across the boundary in QSB form ("can attempt to exploit a bug in these decoders") and the cause sentence; the Qt advisory, the CVE and the Qt versions leave the visible text (the crash is one sentence, framed as a denial of service on its own); paragraph 3 states the behaviour change; paragraph 4 says where it ran (the 4.3.25 cherry-pick with its context conflicts, stand-in services); paragraph 5 names the comparison and what it excluded, the test results and the one untested item; one line on #451; one capture pair; seven folds, one per run, each a complete published log; the model line names every model from the records, Fable 5.1 included.
