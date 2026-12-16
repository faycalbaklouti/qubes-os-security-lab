# PERF-855-BEN-benpr-body round 1 (prose, cut-only + reader), answers by Claude Opus 5.5

Text: pr-ben/body.md, written by Claude Fable 5.1 (prose_writer, WRITER-OUT model=claude-fable-5-1) and edited by
Claude Opus 5.5 before this round (disclosure corrected, TODO attribution fixed, timings moved into the Testing spoiler,
long sentences split). Critic: openai/gpt-6.3-astra. 19 cuts taken as the new text (cut-body.md); reader: lead
restated, 0 open points.

Checked every cut against the facts: all keep the facts true except one. "Each `PCIDevice` still stores only the node
XML string" says the memo already held only the string; ben's memo also held the node object. Restored the fact with
one word ("now") and removed two stray spaces and one trailing space; the corrected text went to round 2 (body-r2.md).
The six failing unit tests the cut attributes to the blockStats probe: checked in the suite output of his head, all six
fail through find_unused_frontend() returning None (or xvdd for a cdrom).
