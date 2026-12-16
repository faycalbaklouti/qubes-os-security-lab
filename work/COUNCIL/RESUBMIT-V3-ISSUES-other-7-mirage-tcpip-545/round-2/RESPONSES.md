# RESPONSES round 2 (prose) - mirage/mirage-tcpip#545

Writer: Claude Fable 5.1 (prose_writer.py). Sentence-level style edits before this round: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra.

## Cuts
All 11 cuts taken as applied (cut-body.md), with one wording fix after the cut (below).

## Reader (RESULT blocking, 1 open point: answers 3 and 4 "not stated")
- Answer 3, "What does the change do? Not stated." FIXED. An issue has no change. The wanted behaviour is what answers this question (it did on the split-dm-crypt item, which came back clean). The expected-behaviour sentence moves into the lead paragraph and becomes "These packets should be dropped like other malformed input, not raised out of `Ipv6.input`." The old sentence in paragraph 4 ("I expect `Ipv6.input` to drop these packets like other bad input.") is deleted so it isn't stated twice.
- Answer 4, "Why this approach? Not stated." NO CHANGE. The question invites "not stated" for an issue with no fix, and the round-1 plan decision keeps this text free of a patch or a proposed design.
- Answer 5 (check all six cases go through `Ipv6.input`, check the driver behaviour, add regression tests). NO CHANGE. The cause permalink shows the single call path. The text already marks the driver behaviour as read from the source, not tested. Tests belong to a future fix.
- Answer 6, "I know of no workaround in mirage-tcpip itself.". DELETED. It holds no required fact.
- Answer 6, AI disclosure. KEPT, as the process requires.
- Answer 7. NO CHANGE. The fold is the harness output that a reader opens to check each case.

## Changes after the cut
- "The stack queued a reply to a valid echo request to the link-local address." became "`Ndpv6.handle` still queues a reply to a valid echo request to the link-local address." The harness calls `Ndpv6.handle` directly (T7 "valid Ping handled and queued reply"), not the whole stack, so the cut's wording claimed more than was run.
- Trailing whitespace removed.
- The revised text goes to round 3.
