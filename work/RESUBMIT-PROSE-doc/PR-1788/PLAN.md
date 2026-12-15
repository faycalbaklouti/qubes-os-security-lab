# Plan: new description of QubesOS/qubes-doc#1788 (text and title only)

Text author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc. The code is settled: commit `8fd757e1`, tree `3f3e1257` (lane RESUBMIT-CODE-doc, council RESUBMIT-doc-1788, shape round clean). This plan is about the description and the title that a judge applies together with that commit. Facts: the code lane's `PR-1788/FACTS.md`. Diff: its patch file. The PR has no comment, review or label (snapshot of 14 Dec 19:17 UTC), so nobody has quoted a sentence of the body that is there now.

## Problem

The body on the PR describes the earlier head ("verifies every part before extracting", "All parts verified"), gives numbers from an earlier run (55 of 56), has no model line and links the proof of the earlier head. The new text has to say what the page's steps do with a modified backup, on what grounds this is a security item, what the changed commands do and what they cost, and how that was checked.

## What a qubes-doc reviewer needs, in this order

1. What goes wrong for someone who restores by hand, without command syntax in the first sentence.
2. Why the title says `[sec:low]`: attacker, what they control, boundary, precondition, what was shown and what was not.
3. Cause and change in behaviour terms, and the one thing the change costs: a temporary file, on a page whose pipe was introduced to avoid files.
4. Where it ran, the result at a glance, one proof link.

## Options

A. The commit body, one verification sentence, the trailer (D2.1 allows this for a one-commit PR).
   - For: the shortest text.
   - Against: it has no security grounds in the project's form (attacker by role, precondition, what was shown), and a `sec` item states them in its first lines (D4.1; the user on 14 Dec about qubes-issues#11412).

B. Four short paragraphs with one table of three rows, the r4.3 sentence, the folds, the trailer: (1) what goes wrong; (2) "Security grounds:" with the attacker as subject; (3) cause, change, the `/tmp` cost; (4) where it ran, the table, untouched backups, one untested item, the proof link.
   - For: the table shows the three outcomes (first part, last part, `qubes.xml`) that prose would need three long sentences for. The reasons for `mktemp` and for a file at all stay in the commit message, which the PR page shows.
   - Against: about 250 visible words plus the table, where the repository's reference is 60 typical and 100 long.

C. B without the table: one sentence with the total (53 of 56 against 0), and the three outcomes only in the folds.
   - For: shorter.
   - Against: the reviewer doesn't see that the last-part case exits with status 0, which is the point that makes the page's own "If this pipeline fails" note insufficient. It also hides that the changed commands leave a shortened image.

## What the maintainers would prefer

- Short doc PR bodies: 89 merged PRs, median 14 visible words, p90 54. "Say what the page now says and why ... and say where the steps were tested" (repository guide, section 6; `doc-style.md`, section 9).
- "AI-assisted is one thing, but unfiltered LLM output is another" (Marek, 14 Dec). One example only: one table of at most 3 rows (D1.3).
- The commit that introduced the pipe: "This saves a lot of disk space and typing." (`ef940956`, qubes-doc#1052). A reviewer of this page will ask what the change does to that, so the cost gets one sentence.
- Security grounds in the project's form, with limits as precise as the impact (`security-writing.md`, sections 2 and 4: "An attacker who controls an update mirror or who can modify network traffic", QSB-122).
- The user's rules of 14 Dec: grounds in the first lines, full traces kept in folds, the model line.

So B. A can't carry the grounds. C drops the one result that explains why the change is needed.

## Decisions inside B for the council to check

1. First sentence: "The v4 emergency restore page has the reader extract each backup part before it is verified, so data from a modified backup ends up in the restored files."
2. The claim stays on which bytes reach extraction. The text doesn't promise a complete image or a failing exit status in every case (FACTS 15 and 25; GPT 6.3 Astra in the code lane's shape round).
3. "Rare" is an inference and is written as one, with its reason: the page is meant for when no Qubes system is available.
4. The one visible limit: `/tmp` has to hold one decrypted part, 100 MiB at most (FACTS 14). The synthetic case of a failed last part without file data (FACTS 25) stays in the proof README.
5. The one untested item: tar implementations other than GNU tar. The page addresses "any GNU/Linux system", and `root.img` parts use the same commands.
6. Program names (scrypt, gzip, tar) are written as plain words, as in the commit message. Backticks only for file names and commands a reader would type.
7. Nothing about steps 1 and 7 (a separate, unconfirmed lead of the code lane) and nothing about the earlier head.
8. Folds: the six of the code lane's `traces.md`, unchanged. The body stays under 65,536 characters (about 51,000).
9. Title: "Emergency restore v4: extract only verified parts [sec:low]", which is the new commit subject plus the unchanged tag (D2.1, D6 row 11). The title on the PR now says "verify every part before extracting it", which the new commit doesn't do. No kind change is recorded for this PR.
10. Model line: finding by Claude Opus 5.5 and verification by Claude Fable 5.2 (attribution.json); patch by Claude Fable 5.2 (the code lane replaced both hunks); review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (council records); text by Claude Fable 5.2.

## Checks

`style-check --kind pr-body --repo QubesOS/qubes-doc` with the title: no FAIL, one sentence per WARN. D6 rows 1 to 14. Every number is in the text or on the proof page it links. The body stays under 65,536 characters.

## Choice (after round 1)

C, as amended by the round: no table and no per-row run counts, the two outcomes in prose, each fact once. GPT 6.3 Astra and Claude Opus 5.5 chose B, Gemini 4 Neon chose C and blocked on the table. The maintainers' own texts decide (security-relevant PRs: median 27 visible words, p90 133, `PRS.md` section 6), and the two outcomes that B was chosen for are now in the visible text. Decisions that changed:

- Sentence 1 states the symptom with "can" and names the page by its title. The cause is the first sentence of paragraph 3, with scrypt as its subject (decision 1).
- The exit-0 case is shown with its five verbatim output lines, errors included (the one example).
- No "Security grounds:" label. Paragraph 2 gives attacker, what they need, the integrity protection, the affected procedure, what was shown and what was not tried. No estimate of how rare a manual restore is (decision 3).
- The size of the temporary file is given as observed: 100 MiB in these tests (decision 4).
- The untested item stays GNU tar, tied to its reason: the status 2 after a failed part is the status of tar (decision 5).
- The folds are cut from the published logs, start with a permalink to the raw log, and a first fold shows the commands (`logs/00-commands.txt`). Two summaries are reworded (decision 8).
- The model line is compiled when the last round is in (decision 10).

Answers to every point: `COUNCIL/RESUBMIT-PROSE-doc-1788/round-1/RESPONSES.md`.

## Session 2 (15 Dec 2026, Claude Opus 5.5)

The writer gate moved the lane from Claude Fable 5.2 to Claude Opus 5.5 at 10:04 UTC. Round 3 was clean with two valid critiques (Claude Opus 5.5 and Gemini 4 Carbon); GPT 6.3 Astra returned nothing. Their points are answered in `RESPONSES-round-3.md`: sentence 2, one sentence of paragraph 2, two of paragraph 3, two of paragraph 4 and the model line changed, nothing else. Round 4, the last regular round, runs on that text with `--author anthropic/claude-opus-5-5`. The option chosen after round 1 stands.
