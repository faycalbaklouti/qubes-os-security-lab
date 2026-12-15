# Plan: new title and body of QubesOS/qubes-gui-daemon#198 (revision of 14 Dec 2026)

Author: Claude Opus 5.5 (the writer gate moved this lane off Fable 5.2). Written 15 Dec 2026.

## Problem

A qube that has the microphone attached keeps getting audio recorded after the user detaches the microphone, as long as it reads the recorded audio slowly or not at all. The PR's code is replaced by a revision (one commit, tree 8d6de2cc, 41+/33-), and the body on the PR is stale and fails the rules of 14 Dec. It is 21,679 characters and says dom0 keeps recording "for about 8 more seconds". It names a lab qube 23 times and has headings, and it has no model line and no security grounds in its first lines.

Sources: FACTS.md and commit-msg.txt of the code lane (tree 8d6de2cc), the proof published at tracker commit a1ef3c18 (README.md, traces.md), the priority re-judge of 15 Dec (tag and claim size), RESUBMIT-ATTRIB/attribution.json and the code council records. The thread was read in the snapshot of 13:08 UTC. It has one comment, by Demi Marie Obenour, which quotes nothing and asks for nothing, and there are no reviews.

## Options for the text

A. The repository's form, carrying every fact D2.3 needs. Plain paragraphs: sentence 1 is the user-visible problem, then the security grounds (attacker, what it controls, boundary, precondition, what was shown). Cause and fix follow in a few sentences that agree with the commit message. Verification is one sentence and one table with three rows and the columns `main`, this change and `main` again. Then one behaviour change, one untested item, the backport clause, and the two questions of FACTS 25/26 as one sentence. A one-line legend for the logs precedes the seven folds of traces.md, unchanged, and the body ends with `Fixes`, `Models used:` and `Written with AI assistance.`. About 300 visible words.
B. Minimal, like marmarek's gui-daemon#189 ("See commit messages"): the grounds, the table, the proof link and the folds, leaving the mechanism to the commit message. About 130 words.
C. A, plus the must-keep and older-ring tables visible. About 450 words.

## Trade-offs

- A is about twice the repository's long reference of 130 visible words (guide section 6: median 24, p75 49). It carries the two points that change the merge decision, though. One is the behaviour change: after a long stall the qube gets old audio, up to `maxlength`, and pacat's memory grows with it. The other is the `-b`/`-n` help text, which no longer matches the code.
- B is closest to the repository's sizes. But D4.1 needs the grounds in the first lines of a `sec` item from an outside contributor, and B would hide the behaviour change and the help-text question in the folds or the commit.
- C repeats what the folds and the linked proof already show (D1.3: one example).
- Folds: traces.md has 56,805 characters. With about 3,500 characters of visible text and trailer the body stays under GitHub's 65,536. Keeping all seven folds follows the user's rule (full traces, folded) and the code lane's push.md step 7. The folds name the qube `mic-test`, by role, and carry no host names. They mention KSM only in log headers, where the claims are about timing and memory.

## What the maintainers would prefer: A, cut toward B

- qubes-gui-daemon guide, sections 6 and 8: plain paragraphs, no `## Summary` templates (#178 and #179 are the counterexamples). marmarek's #177, a pulse fix of 98 words, is symptom, evidence, fix.
- In #189 marmarek put the security reason in the commit message. For our `sec` item, D4.1 puts the grounds in the body's first lines.
- Ben, core-admin#905: AI descriptions are too verbose. So: no headings or lists, one table, the mechanism only as far as a reviewer needs it to judge the design.
- marmarek on #172: "Do you have a test case for this?" The table and the folds are the test case.

## Decisions on content

- Claim size (priority re-judge of 15 Dec): say what was measured. On `main` the detach took effect only when the test program read at normal speed again, 64 s after the detach in the longest test; the fold shows the 70 s slow phase. Claim no upper bound in either direction, and cover the slow reader and the reader that reads nothing.
- Title: the commit subject plus the re-judged tag, `pulse: wait for record vchan space in the main loop [sec:mid]` (51 characters before the tag). The issue gets `[sec:mid]` through its own retitle item, so issue and PR share the tag.
- Links: one link to the published README at a1ef3c18. FACTS.md's own links are broken by a placeholder swap (`.../README.md/kit/...`) and are not used.
- Left out: Demi Marie's comment (no reply owed), the vchan-event flood that can starve the QubesDB watch (present on `main`, a tracker note), the `paplay` check, the real-agent table, run times and host versions beyond Qubes OS 4.3.2.
- Model line: `finding by unknown` (attribution.json has no finding record for #198 or #11368). Verification and patch are the code lane's record: Claude Opus 5.5 and Claude Fable 5.2 for both. Review lists the code council's critics (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2, and Claude Opus 5.5 in the plan round) and this text's critics. Text is by Claude Opus 5.5. The replaced commit (Gemini 4 Carbon) and the replaced body (Gemini 4 Neon, Claude Opus 5.5) are left out of the line, because nothing of them stays on the PR. The queue item records this under `not_in_the_line`. This is a choice for the critics: the alternative is one clause naming the replaced first version.

## Decision

(filled in after round 1)
