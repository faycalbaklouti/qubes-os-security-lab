# Plan: PR body, title and reply for the revision of QubesOS/qubes-core-admin#999

Written by anthropic/claude-fable-5-2 (lane REV-999-DEDUP) after the shape review of the code said `ship`. Facts
and quotes are in `texts/CONTEXT.md`.

## Problem

Marek named this PR twice on 14 Dec: for its description ("unfiltered LLM output") and for its code ("the amount of
duplication"). The code is rewritten as one commit. The body on the PR still describes the old code in 448 visible
words, so it has to be replaced, and the thread needs one reply that says what changed.

## Code decision, for the record

This part was not reviewed as a plan: the code was written before the council rule and went through three shape
rounds instead (`COUNCIL/REV-999-SHAPE`). The options weighed before writing are in `NOTES.md`:

1. Marek's sketch taken literally, `_expire_rules()` removes and reports. That is the PR head: five new methods.
2. The timer calls `save()`, `save()` drops expired rules from `self.rules`, and one helper arms the timer from
   `load()`, `clone()` and `save()`. Chosen: one new method, +32 -12 outside tests.
3. `load()` and `clone()` call `save()`. Rejected: a new disposable has no directory yet, and every qubesd start
   would rewrite each `firewall.xml`.

## Options for the body

Every option keeps what our rules require: the problem in two sentences, the security grounds, the proof link,
four folded traces, the issue line, the release line, the model line and the disclosure line. The grounds and the
trailer lines alone are 129 visible words (67 and 62), so no option gets near the repository's own sizes. Word
counts are measured on candidate texts with the checker's counter.

A. Full (the draft, `texts/pr-body.md`, 291 visible words). A paragraph of five sentences on cause and fix (61
   words), and the result as a table of two rows (53 words with its lead-in).
B. Lean, 273 words. Replaces the cause and fix paragraph by two sentences: "The commit message has the cause and
   the change." and one sentence on what goes beyond the fix (qubesd now loads each qube's rules at start and logs
   a warning for a `firewall.xml` it can't load; the existing expiry test changes). Keeps the table.
C. As B without the table, about 232 words. The result moves into the last sentence of the security grounds
   ("Shown on Qubes OS 4.3.2: ..."), and the before and after details stay in the folds and the proof.
D. Minimal, 178 words: "See commit message.", the security grounds, one sentence with the result and the proof
   link, the trailer lines.

Trade-offs:

- A answers on the PR page the two questions Marek is likely to ask about his own code (why the timer no longer
  reloads the file, why his `test_006` changed). It repeats the commit message and is 1.6 times the "long"
  reference for this repository.
- B sends the reader to the commit message for cause and fix. Marek merges commits as written and reads them. It
  saves only 18 words over A, because what goes beyond the fix still has to be said.
- The table (A, B) shows both cases before and after in one glance, and it is the visible evidence that the fix
  works. C saves its 53 words and leaves that evidence one click away.
- D also drops the behaviour change beyond the fix and the reason for the edited test from the page.

Maintainers' preference: shorter. Their own PRs here have a median of 24 visible words, "See commit message" is a
usual form for a one-commit PR (#972), ben-grande asked us for less verbose descriptions (#905), and Marek's remark
is about unfiltered output. Against D: our rules want the result visible, and a security fix with no visible
evidence invites the question whether it was tested.

Proposed: B. If the council values the shorter page over the visible table, C.

## Options for the reply

R1. Two sentences (the draft, `texts/reply.md`, 39 words; 65 with the disclosure line): what the rewrite did, then
    the size before and after.
R2. One sentence, about 15 words: "Rewritten without the duplicated code; the diff is +111 -14 instead of +589 -26."
    as two short sentences.
R3. No reply; the push and the new body speak.

Trade-offs: R1 tells Marek that his first review request is done (`save()` drops expired rules from `self.rules`,
one place schedules). R2 is the length of the replies maintainers approve (median 13 words) and leaves the detail
to the commit. R3 breaks our own rule that a revision comes with a short reply.

Proposed: R1, shortened if the council prefers R2.

## Other decisions

- Title: the commit subject plus the tag, `firewall: schedule rule expiry on load and clone [sec:mid]`. The old
  title names a resync step the commit no longer has.
- The reply is one top-level comment. His two review threads were answered on 11 Dec, and the duplication remark was
  made in the status room.
- The old body is replaced in one in-place edit; nothing in it was quoted by a person.
- Push, body edit and reply not before 2026-12-15T11:43Z, one day after his remark.
- Disclosure: the body ends with the model line and `Written with AI assistance.`; the reply ends with the
  parenthesised form.
