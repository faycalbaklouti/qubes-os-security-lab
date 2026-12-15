# Plan: new body of QubesOS/qubes-mgmt-salt#50 (revision 17909d5f, tree 2875bb75)

Written by Claude Opus 5.5 (the writer gate chose it; Fable 5.2 access is constrained), 15 Dec 2026.

## Problem

The body now on GitHub (51,728 characters) describes the earlier commit 81774bc7: a random name suffix, the #10243 handling, lab qube names in the visible text. The judge will push the rewritten commit 17909d5f, so the body must be written again from `RESUBMIT-CODE-mgmt-salt/PR-50/FACTS.md` and the final diff, under the rules of 14 Dec: the four security grounds in the first lines, full traces folded, the full model line.

## Reader

marmarek (52 comments and reviews in this repository) and DemiMarie. They know qubesctl and its management DispVM. They need: what breaks and why it is a security issue, what the change does and what it changes for users, how it was verified. Nobody has commented on the PR or on QubesOS/qubes-issues#11412, so no quoted sentence has to be kept.

## Options

A. The commit body as the PR body (the repository's habit: 51% of merged bodies equal the commit message; the repo guide, section 6: "Maintainers often paste the commit body directly as the PR body"), turned into the present tense, plus a `Security grounds:` paragraph and one verification sentence. Trade-off: about 310 visible words, and the commit's first paragraph repeats the grounds.

B. The skill's model for a security fix (qubes-description-quality `references/examples.md` section 6, the core-admin#1029 rewrite): (1) the symptom in one or two sentences; (2) `Security grounds:` with attacker and what they control, the boundary, the precondition and that paranoid mode is opt-in, and what was shown before and after; (3) cause, the change in behaviour terms, the leftover-DispVM behaviour change (D2.3), the cleanup and the 4.3 guard in one sentence each, the untested core-admin main case (D2.3, FACTS 7); (4) verification: built from the spec, installed in dom0, three arms, normal use and nine failure cases, the proof link. No code block; the decisive error line quoted inline. About 240 visible words.

C. B plus the one verbatim example (FACTS 11: `main` against this change, eight lines) in the visible text. Trade-off: the effect is visible at a glance, but it repeats the first two folds directly below and adds about 50 words of output.

Preferred: B. Evidence: the skill's own security-fix model has no code block; this repository's merged PRs are short (non-empty median 29 words, p75 53, 7 of 45 mention testing in one or two sentences, 0 use folds); D2.6 puts the full traces right below the prose; FACTS 6 records that the code council (round 7) asked the text to say why the guard matters on 4.3, so that stays as one sentence. The text will run past the repository's long reference (120 words) because a `sec` item needs its four grounds and D2.3 needs the behaviour change and the untested case; a second D0 pass replaces any cut.

## What goes where (FACTS.md numbers)

- Visible: 1, 2 (symptom); the four grounds; 3 (cause); 4 (the change, with the quoted "already exists" error); 5 (one clause); 6 (one sentence); 7 (one clause); 8 (behaviour change); 9 as one clause only (the name stays the one the Salt documentation tells users to look for); 10 (verification and the proof link); 25 (`Fixes` line).
- Folded: `RESUBMIT-CODE-mgmt-salt/PR-50/traces.md` byte for byte (five folds: before with the shipped package and `main`; with the change; the change reverted; normal use; a start failure and Ctrl-C during the start). The body is about 55,000 characters, under GitHub's 65,536.
- Proof page only: 12-18 (tables, versions, lint, build hashes, the not-run list). Dropped: 19-24 (backport, #10243, the shared-prefix clash, the Ctrl-C race in `main`, stale rules after SIGKILL, the PR's history).
- Considered and left out of the folds: the restore log (2.7 KB). It is on the proof page; in the folds its lab note about an unset global `management_dispvm` would raise a question the PR doesn't answer.

## Terms and style

"management DispVM" (the title and the commit subject use it), "qube", "Salt pillar", "qrexec policy rules", "paranoid mode". No qrexec service names in the prose (W11: at most two identifiers per sentence); `work` only inside the quoted error line and the folds. "the user" for the person who restores the backup; no "we".

## Title and trailer

- Title unchanged: "Always create a new management DispVM [sec:mid]", the commit subject plus the same tag as QubesOS/qubes-issues#11412. SEC-KIND-XFAM/final has no record for either item, so no title.txt.
- Trailer, after the folds: `Fixes QubesOS/qubes-issues#11412`; `Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Neon, patch by Claude Fable 5.2 (commit message edited by Claude Opus 5.5), review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.` (attribution.json for the finding and the first verification; the code lane's transcripts and council rounds 1-9 for the rest; this lane's critics added if a new model answers); `Written with AI assistance.`

## Questions for the critics

1. Are the security grounds complete and calibrated: opt-in paranoid mode, a backup qube whose name must match a target the user later manages, root in that target plus its pillar?
2. Should the sentence on the 4.3 guard stay visible, or is the commit message enough?
3. B or C: should the eight-line example be visible?

## Choice after round 1

Option B, as both valid critics chose (GPT 6.3 Astra and Gemini 4 Neon; Gemini 4 Carbon timed out). Changes from round 1: one symptom sentence, then the grounds with the attacker, what they control and the precondition; a three-row result table as the one example; no failure count; the cleanup sentence limited to failures between creation and start; the 4.3 guard as a reason, without the earlier tree's hang; `work` only in the folds; the restore log as the first fold, before the code lane's five folds. Kept: "management DispVM" as the one term (W9), and the claim limits on the proof page. Answers: `round-1/RESPONSES.md`.
