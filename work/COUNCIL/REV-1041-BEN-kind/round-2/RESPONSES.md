# RESPONSES, REV-1041-BEN-kind round 2 (prose; author Claude Opus 5.5)

All three critiques valid; all keep `[bug:low]` and the edit-in-place of #11418 with a title-only change on #1041. Only text, no code (`git diff --shortstat` n/a); the edit still touches two sentences of the body.

## GPT 6.3 Astra
- BLOCKING, "Until then, qrexec policy for those tags treats it as if it already ran the new template." implies the mismatch lasts until shutdown, but the trace shows a qubesd restart (F) and a second change (C2b) restore the old tags: fixed. New sentence: "The qrexec policy then evaluates calls from the old system with the new template's tags." It says nothing about how long; the summary already says "first switches", and F and C2b stay in the trace.
- "The qube gets the same access at its next start" has no clear antecedent: fixed, replaced (see Neon BLOCKING 1).
- Title "at once" leaves the reader to infer why it is wrong: fixed with "early": "Whonix and Kicksecure tags follow a running qube's new template early [bug:low]" (69 characters before the tag). The suggested "change before a running qube switches templates" is 74 characters and reads as if the switch itself came later.
- PR title and edit scope, evidence and structure: kept as planned (suffix only at head 452403495fdd, quoted body untouched, clock example, workaround, release limit, references and trace kept).

## Gemini 4 Neon
- BLOCKING 1, the new sentence in Additional information (no antecedent for "the same access", one direction only, hedge, "gets" for a consequence): fixed. New sentence: "This isn't a security issue: only the administrator can change the template, and the qube will get the new template's policy at its next start anyway." It names the policy instead of "access", covers both directions, uses "will" for the next start, names who triggers the change and says plainly why it isn't a security issue (D4.2), without "mostly".
- BLOCKING 2, leftover "The test showed no Tor bypass, IP address leak or code execution.": fixed, removed. The non-security sentence above replaces it, and the trace is unchanged.
- W1 "qrexec policy for those tags" and S4 "as if it already ran": fixed by the new sentence (policy evaluates calls with the tags).
- Title 71 characters and stiff: fixed (69 characters, "early").
- Mention the retitle in the next review reply: rejected. The comment's first sentence already agrees the effect is mostly usability, and the title change shows in the timeline right after it. A sentence about our own tag gives ben nothing to act on (D1.5).

## Gemini 4 Carbon (no blocking points)
- Title over 70 characters: fixed (69). The possessive "a running qube's" stays: W12 allows one possessive on a qube ("the qube's netvm is fine"). "at once" overstating later switches: fixed with "early".
- First edited sentence, two "it" pronouns: fixed (the new sentence has none). The untouched rest of the Brief summary (past tense of the reproduction, the clock example): kept, outside the two-sentence edit; the reproduction sentence is a specific run, where past tense fits (S4). A reverse-direction example is not added, to keep the edit to two sentences; the trace shows both directions.
- Second edited sentence (antecedent, causal "so", "or code execution"): fixed by the new sentence and by removing the Tor and code execution sentence.
- PR title only while open at 452403495fdd, any later revision titled from its new subject with verification in the bold spoiler: accepted; that is in the queue notes.

Next: round 3 on the revised body and titles.
