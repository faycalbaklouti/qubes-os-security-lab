# Round 2 responses (prose, cut + reader), mirage/mirage-net-xen#128 - author Claude Opus 5.5

## Reader BLOCKING (answers 3 and 4: what the patches change is not stated)
Accepted. The final text takes the cut text and replaces "The patches pass all checks and are for discussion." with three sentences that say what the patches do (bound `ack_requests` by the unanswered requests, cap `rx_grants` at the ring size, log unexpected TX statuses instead of raising, respond to every fragment when assembly fails), all from the proof README's patch list. Round 3 checks it.

## Cuts (11 applied)
All 11 taken as they are.

## Restored or changed after the cut
- Removed a leading space before "If the frontend advances" left by the cut (whitespace only).
- Added the patch sentences above (reader point).

## Reader answer 6 (skimmed sentences)
- "The harness compiles mirage-net-xen 2.1.9 (...) and shared-memory-ring 3.2.1." kept: it names the exact code the harness ran, which is the evidence tier a maintainer needs.
- "The patches pass all checks and are for discussion." replaced, see above.
- Disclosure sentence: always stays.

## Reader answer 5 (questions a maintainer would ask: which checks belong in shared-memory-ring)
Not added to the issue: the issue asks the maintainers which shape they want; it's their decision, and the proof page has both patches.
