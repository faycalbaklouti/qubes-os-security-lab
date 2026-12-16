# Round 2 responses (prose, cut + reader), mirage/shared-memory-ring#45 - author Claude Opus 5.5

RESULT clean. Cut text taken, with one restoration.

## Cuts (6 body, 1 title)
1. Lead rewrite: taken.
2. "without checking whether prod - cons exceeds the ring size": taken.
3. Delete "In the firewall the peer is ...": taken (the next paragraph names both peers).
4. REPLACE the quoted sentence with "We didn't test 32-bit wraparound live.": REJECTED and restored word for word. palainp quoted "The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them." on 15 Dec, and quoted text is never changed (D3.8). The correction right after it says the unit-test part is wrong.
5. "Correction: the unit tests don't take Ring.Rpc across 2^32.": taken.
6. Split of the #46 sentence: taken.
Title: "The peer's impossible producer index crashes qubes-mirage-firewall [bug:mid]": taken.

## Restored after the cut
- The quoted sentence, word for word (cut 4).

## Reader answer 6
- "Correction: ..." kept: it is the correction of the quoted sentence that the round-1 critic required.
- Disclosure: always stays.
