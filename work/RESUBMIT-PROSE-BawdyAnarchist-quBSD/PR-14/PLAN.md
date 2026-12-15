# PLAN: the body of BawdyAnarchist/quBSD#14 (prose)

Claude Opus 5.5, lane RESUBMIT-PROSE-BawdyAnarchist-quBSD, 15 Dec 2026. The writer gate chose Opus 5.5 because Fable 5.2 access is constrained (`family.note`). The code stays as it is (head `286891d`, tree `30ed3291`, RESUBMIT-CODE-BawdyAnarchist-quBSD PR-14/DECISION.md), so only the body is written again, from FACTS.md and the final diff. The title keeps its tag: `xephyr-xclip: clear Ctrl/Shift state on key release [sec:low]` (no SEC-KIND-XFAM change for quBSD; #13 is being retitled to the same `[sec:low]`).

## Problem

The body now on #14 opens with variable names, has no security-grounds opening, spends its second paragraph on the PR's history (dropped hunks, rebase, the old head's `chflags` bug) and has no model line. Parts of it were written by Gemini models, so it is written again, not edited (D2.9).

## What the reader needs first

The reader is the broker's author. In order: what a jail can do (no code names), why that is a security problem in the terms of their own spec, how rare the precondition is, the cause in one sentence with a permalink, and the before and after result.

## Options

- A. Symptom paragraph; a "Security grounds:" paragraph (attacker by role and what it runs, the boundary with the spec's own sentence, the opt-in precondition, what was shown); cause and fix in two sentences with one permalink; verification in a few sentences with a 3-row table; one limitation sentence; the proof link; one fold per run (before, after) with the complete logs and raw-log links; `Refs #13`, the model line, `Written with AI assistance.`.
- B. As A, with the grounds woven into the first paragraph and no label.
- C. Edit the current body in place: drop the history paragraph, add the model line.

## Trade-offs

- A shows at once why the tag is `sec`, which the user asked for on 14 Dec ("Always clarify under what grounds you're labeling things as a security issue"), and it uses the maintainer's own spec sentence for the boundary. It is longer than this repository's norm.
- B reads more naturally but hides the grounds inside the symptom; people who label by title need the reason easy to find.
- C keeps variable names in sentence 1 and text written by Gemini models, and appends instead of regenerating (D2.9).

## What the maintainer would prefer, with evidence

- Short text: no commit body in 1,769 commits (RESUBMIT-CODE PR-14/REPO-NORMS.md); the one merged outside PR had an empty body (https://github.com/BawdyAnarchist/quBSD/pull/11, API: `"body": null`); their LLM instructions ask for "Minimal non-verbose comments" (c_code/xephyr-xclip-spec.md line 127).
- Their own security terms: the spec's "Isolation by Design" says focus tracking plus host-side key press validation "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" (spec line 123). Quoting it is the shortest proof that the paste check is a security property of their design.
- There is no maintainer comment on #13 or #14 to go by (API at 15:19Z: 0 comments, 0 review comments on #14; the only comment on #13 is ours).

## Choice

A, as short as the four grounds allow. The 5-row table becomes 3 rows (Ctrl+V as the regression row, the two leak rows); the other rows stay in the folds. Build flags and versions go into the first fold; the untested installer and middle-click paste stay on the proof page. Code links point at the current `main` `74b1000`, whose `c_code/xephyr-xclip.c` and spec are byte-identical to `54b18b3` and `ff1a077` (checked 15:21Z). `Written with AI assistance.` stays last: the body now on the PR and our comment on #13 both end with it, and the model line goes right before it.
