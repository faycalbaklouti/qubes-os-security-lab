# PR text round 1 responses (author: anthropic/claude-opus-5-5; writer: prose_writer.py on claude-opus-5-5)

RESULT clean (cut critic and reader: openai/gpt-6.3-astra; 10 cuts applied, reader restated the lead, 0 open points).

Final text: `texts/pr-body.final.md` = the cut text, byte for byte (sha256 b9f0efbfc2ab30e64e281f205c712a182ca40a669698f4347ac610415f61a536). No fact had to be restored.

Sentences the reader quoted in answer 6, all kept:
- "The patch description explains how the crash dumps match this race." The reader asks about exactly this in answer 5, and the sentence says where the answer is.
- "The patch applies to 6.18 (offset -1), but a backport needs another number because stable-6.18 already uses Patch41." The reader asks about the 6.18 backport in answer 5; the sentence is the one limitation that changes the maintainer's backport decision.
- The AI disclosure always stays.

Reader answer 5 also asks whether the fix went upstream. The text says that no upstream fix is pending. A patchless xen-devel report is queued separately (KERNEL-GNTTAB-DEFERRED-20261217-xen-devel-report); if it goes out before this PR, the judge may add one sentence with its link after "I found no fix pending upstream." (a judge fix, which then gets its own round).

Reader answer 7 (what ran without the delay): the Testing fold covers it (45 minutes on the official 7.3.9-1, normal use and a 45-minute soak on the fixed package), and the proof page has the numbers.

style-check --kind pr-body on the final text: 0 failures, 2 warnings (T6 on the sentence above, which points to the patch description rather than describing the PR itself; S6 on the one-line disclosure the checker requires).
