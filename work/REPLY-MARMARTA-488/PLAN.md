# PLAN: reply to marmarta on QubesOS/qubes-manager#488

Problem: marmarta closed #488 (`Show text from other qubes as plain text [sec:mid]`) at 16:12 UTC on 15 Dec with
"I am not reading this dissertation, rewrite this in normal, readable, concise manner, I do not want to read a novel."
The user decided (15 Dec ~16:45 UTC) to answer instead of rewriting. The content points are the user's; this plan
only settles order and wording.

Verified facts the reply may use:
- The visible text above the folds is about 540 words including the model line; the rest are 7 collapsed `<details>`
  blocks with raw logs. It has one before/after screenshot pair.
- She asked for screenshots of GUI PRs and testing on Qubes OS on qubes-desktop-linux-manager#366 (11 Dec).
- Security problem (from the body): a compromised UpdateVM, or a compromised qube that holds backups, can make dom0
  decode an image of its choice in the Template Manager and in the backup/restore tools, because those show text from
  the qube as Qt rich text. Dom0 drew SVG and PDF images sent by those qubes on Qubes OS 4.3.2.
- Of our PRs she closed (desktop-linux-manager#362, #364; qubes-manager#487, #488), only #488 is tagged `sec`. So the
  reply makes no claim of a pattern of rejected security fixes; it talks about this PR only.

Options:
A. Short reply (4-6 short paragraphs, ~200 words): direct answer first, then the user's points, then the question.
B. Very short reply (2-3 sentences) that only asks for concrete criticism. Drops most of the user's points: rejected,
   the user listed the points to make.
C. Reply plus a rewritten short body. Rejected: the user decided not to rewrite.

Choice: A. Order:
1. Direct answer: the length is there because the change needs it; a shorter text would drop facts a reviewer needs.
2. She is free to reject any PR.
3. Her comment names nothing wrong in the code or the text, so it reads as a rejection of LLM-written work, not of
   this change.
4. The security problem in two plain sentences; it stays the same whoever wrote the fix, so it shouldn't be ignored
   or put down to the text.
5. The visible text is about 540 words with the before/after screenshots she asked for on #366; the logs are folded.
   It was written to be as clear as the change allows; a human-written version would be as long, because it has to
   cover three tools, two kinds of qube and how it was tested.
6. Ask: please point to what is wrong in the code, or which parts of the description are unclear or unneeded.
7. Trailer: `Written with AI assistance (text by Claude Opus 5.5, review by <critics>).`

Decision after round 1 (see RESPONSES-round-1.md): option A in four short paragraphs: answer plus scope, security
problem (SVG from both qubes, PDF from the UpdateVM only), description and screenshots (about 440 words above the
folds; the model lines sit below them), her call plus my reading of her comment plus one direct question. Cross-repo
reference written in full. Trailer filled from the council record.

Tone: calm, no swearing back, no sarcasm, no apology, no helpdesk phrases, no defensiveness about AI beyond one plain
sentence. Maintainers' replies have a median of 13 words (description-quality D5.1); this one is longer because the
user asked for several points, kept to short paragraphs.
