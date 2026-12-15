# PLAN r14, part 3: palainp merged #14 after round 7

Author: Claude Opus 5.5 (lane TIGHTEN-COMMENTS, 15 Dec 2026 11:15 UTC). Parts 1 and 2 are PLAN-shared.md and PLAN.md;
their text passed round 7 on 14 Dec and is comment.md, unchanged.

## Problem

palainp merged palainp/qubes-mirage-dnshole#14 on 15 Dec at 10:40:58 UTC, with no comment and no review, after round
7 cleared our rewrite of comment 7676368626 (thread-now.md). The brief says: if the thread has moved on so that an
edit would confuse readers, change nothing except the closing line, and say why. Does the merge make the rewrite
confusing, and what should the judge apply?

## Options

A. Closing line only: the posted text (original.md) with its last line replaced by the model line
   (r14-closing-only.md).
B. The round-7 text, unchanged (comment.md).
C. No edit.

## Trade-offs

- A keeps every word palainp read before he merged. But it posts the body again with its two trace folds, and the
  style checker gives it 141 failures (r14-closing-only-style-check.txt): the two lab qube names, 14 times, and
  public addresses, mostly the test name's address and the DNS root servers in dnshole's log. Nothing goes out with a
  failure (AGENTS.md, rule 6), and removing names and addresses from verbatim traces would change the traces.
- B gives the same results as the posted text, in the same order: both points of #12 fixed, the three probes, the
  regression checks, the three untested items, the image hash, #13 closed. No sentence depends on the PR being open,
  and "I closed #13 in favour of this PR" is still true. The traces stay behind the link to the record, which the
  posted text already linked. Nobody replied to or quoted the comment, here or on #12.
- C leaves the comment without the model line that the user's rule of 14 Dec asks for on every post we made.

## What the maintainer would prefer, with evidence

- palainp merged without a word, so the comment's answer to his request to test the PR ("Yes, #14 fixes both
  points of #12 in my test") is the record of that test; B keeps that sentence word for word.
- An edit in place adds no post to his thread.

## Choice

B. The merge makes no sentence of the round-7 text stale, so the edit doesn't confuse a reader of the merged PR, and
A can't pass the checker. The queue note replaces the condition "#14 still open on head db3cdc8d" with: #14 merged at
head db3cdc8d (merge commit 0f72c419), and no comment, review or reply after ours, on #14 or on #12.
