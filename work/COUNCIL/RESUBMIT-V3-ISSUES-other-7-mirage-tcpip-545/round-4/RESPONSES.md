# RESPONSES round 4 (issue) - mirage/mirage-tcpip#545

Granted by the orchestrator (GRANT-ROUND-4, 16 Dec 05:53Z) as `--kind issue`. Text: the round-3 cut text (Claude Fable 5.1 draft, Claude Opus 5.5 edits). Critic and reader: Gemini 4 Neon (ai-gateway route). RESULT clean.

## Cuts
All 4 cuts are taken. The final body is round-4/cut-body.md byte for byte; I didn't restore or change any word after the cut, so the cut's leftover trailing space and double space stay (Markdown renders them as single spaces).
- DELETE "Cstruct ": taken. The exception text in the fold still names Cstruct.
- DELETE "The stack should drop them like other malformed input.": taken. The first sentence still says the stack raises "instead of dropping them", so the expected behaviour stays in the text.
- DELETE "unchanged ": taken. "main's IPv6 and checksum code" at 6147c0c still says which code was tested.
- DELETE "A valid echo request to the link-local address queues a reply.": taken. The control case stays visible in the fold (`[PASS] T7_regression_valid_icmpv6_ping`), so no required fact is lost.

## Reader (0 open points)
- Answer 1: restates the lead correctly. No change.
- Answer 2: restates what goes wrong correctly. No change.
- Answer 3 ("Not stated, no proposed change"): correct for this issue, which proposes no fix. Under `--kind issue` it doesn't gate. No change.
- Answer 4 ("Not stated"): allowed. No change.
- Answer 5, review questions for a future patch (where to put the bounds checks, adjacent unchecked reads, drivers that don't catch callback exceptions, the reachability preconditions in `Parser.packet`, in-repo regression tests): these belong to whoever writes the fix. The issue doesn't claim anything about them, so it needs no change. On reachability: the reader is right that `Parser.packet` drops packets not addressed to a local or multicast address, so "reaching an IPv6-enabled unikernel's interface" is broad. I kept the sentence as it is so the final body stays the exact round text. It holds the who-hits-it fact, and the six cases and the harness log show exactly which packets fail.
- Answer 6, skimmed sentences: none were deleted, because each one holds a required fact. "Any such packet reaching ..." says who hits it. "A dune harness compiles ..." gives the evidence tier (a harness, not a unikernel) and explains the fold. "I checked main at 6147c0c, not older releases." gives the affected release scope. The proof-page sentence is the link to the harness and full log.
- Answer 7: the fold holds the decisive harness lines, and the full log is on the proof page. No change.
