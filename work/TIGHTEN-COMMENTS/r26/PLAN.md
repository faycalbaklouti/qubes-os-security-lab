# PLAN r26: our comment 7674964247 on our own PR mirage/mirage-qubes#84

## Problem
Our note of 13 Dec 15:24 UTC says the PR was cut down to four commits, then repeats in one 60-word sentence the four
results that the PR text shows in a table, and links the same record the PR text links. No maintainer has commented
on the PR.

## Options
A. Change the closing line only.
B. Keep what only this note says (the PR was cut down; what was left out; where that is asked) and point to the
   description for the results.
C. Delete the comment, since the description is complete.

## Trade-offs
C isn't an edit in place, and the note is the only text that tells someone who read the first version (other title,
size caps included) that the PR changed. A keeps the repetition.

## What the maintainers would prefer, with evidence
- qubes-description-quality D5.2: a revision reply is one or two sentences on what changed and where.
- palainp (Qubes forum, post 44428/101) on our Mirage PRs: "a lot of code lines that are very focused on issues";
  the note should say plainly what is out.

## Choice
B.

## Claims, each with the place a reader can check it (the PR text is in thread.md)
| # | Sentence (short) | Where |
|---|---|---|
| 1 | four small commits: the three parsing fixes from #83 and one negative-size check in Msg_chan.recv | PR: 4 commits, +8/-14; PR text, first sentence |
| 2 | the size caps, the start_connection error handling and the checks on dom0 messages are left out; #85 asks which of them the maintainers want | PR text: "Upper bounds on message sizes, start_connection error handling and checks on dom0-only messages are not in this PR. They are the open questions in #85" |
| 3 | the description has the results of the retest on bare-metal Qubes OS 4.3.2 | PR text, "Tested" |

## Model record for the last line
The revision, its tests and the posted note: lane MV2, Claude Opus 5.5 (152 assistant messages), judged by JQ-MV2 on
Claude Opus 5.5. This text: Claude Fable 5.2.

## After round 1 (answers in RESPONSES-round-1.md)
The posted wording is back for the two points the critics blocked ("dom0-only messages" as the PR text says;
"asked about them in #85"), the clause "instead of one in each of the three framings" is restored, and the retest is
one first-person clause. Claim 2 now reads: left out the size caps, the `start_connection` error handling and the
checks on dom0-only messages; asked about them in #85 (posted comment; PR text; title of #85: "Which checks do you
want for malformed messages (size caps, start_connection errors, dom0 messages)?").
