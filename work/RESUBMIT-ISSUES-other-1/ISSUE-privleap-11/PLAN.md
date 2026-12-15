# Plan: body of Kicksecure/privleap#11

Problem. ArrayBolt3 quoted the body's first sentence in two parts. He answered that the reset is fixed in 64790b14 on his arraybolt3/trixie branch, not yet merged, and that duplicate StreamStdin keys are "still a bug, will fix". b147e2b on that branch (13 Dec) now refuses a second StreamStdin key; master f78dcfdd has neither fix. Our PR #12 was closed in favour of his branch, so the body's link to our patch is stale, and there is no model line.

Facts: FACTS.md in this folder.

Options.
A. Keep the quoted first sentence word for word. Rewrite the second sentence in plain words (it wasn't quoted; the original text is by Gemini 4 Neon, so an Opus rewrite also follows the rule that Gemini text gets rewritten before it goes out). Replace the patch paragraph with one sentence saying where both fixes are (the two branch commits, not on master yet). Add the model line.
B. Only add the model line and leave the stale patch paragraph.
C. Don't edit the body.

Trade-offs. A changes only unquoted text, and the thread keeps its meaning. B and C keep a link to a patch we withdrew, and C leaves out the disclosure the user asked for on every item.

Maintainers' preference. ArrayBolt3 quotes exact sentences and answers each one (his comment of 13 Dec), so the quoted sentence must not change. The rest should state only what the code shows. Choice: A.

Decision (to be confirmed by the council): A.
