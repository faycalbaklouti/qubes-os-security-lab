# Council RESUBMIT-V3-mirage-shared-memory-ring-PR-46-body, round 1 (prose, mirage/shared-memory-ring), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 46 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mirage-shared-memory-ring-PR-46-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The peer controls that index, so no wrap is needed." WITH "No wrap is needed."
- REPLACE "The cause is in `Back.ack_requests` and `Front.ack_responses`, which loop while `cons != prod`." WITH "`Back.ack_requests` and `Front.ack_responses` loop until the indices match."
- REPLACE "This PR takes the distance from our consumer to the shared producer index modulo 2^32, like RING_IDX in C." WITH "The consumer now computes the distance to the shared producer index modulo 2^32, like RING_IDX in C."
- REPLACE "If that distance is larger than the ring, the consumer raises `Failure` with the ring name and both indices, before it consumes any slot." WITH "If the distance exceeds the ring size, the consumer raises `Failure` with the ring name and both indices before consuming any slot."
- REPLACE "`has_unconsumed_requests`, `has_unconsumed_responses` and `Front.to_string` use the same distance." WITH "Both checks for unconsumed entries and `Front.to_string` use the same distance."
- DELETE "Our own counters and the event writes are unchanged."
- REPLACE "The first commit makes lwt_test fail when a test case fails. Until now, `dune runtest` passed even with failing cases." WITH "`lwt_test` now reports failures to `dune runtest`, which previously passed despite them."
- REPLACE "The last commit adds tests for Back and Front." WITH "New tests cover Back and Front."
- REPLACE "The mask is `Int64.to_int 0xffff_ffffL` so that it still compiles where int has 31 bits. On such a platform the mask is -1, the distance stays signed, and negative values are rejected." WITH "`Int64.to_int 0xffff_ffffL` compiles with 31-bit ints. There the mask is -1, the distance stays signed, and negative values are rejected."
- REPLACE "I couldn't compile or run this on 32-bit OCaml, so please check that case." WITH "Please check 32-bit OCaml. I couldn't build or run it there."
- REPLACE "I built qubes-mirage-firewall 1c582c8 once against main and once against this branch." WITH "I built qubes-mirage-firewall 1c582c8 against main and this branch."
- REPLACE "With this branch, the firewall logged the `Failure` and kept running in both cases, and after the client attack the other client still passed all four checks." WITH "On this branch, the firewall logged `Failure` and kept running in both cases. After the client attack, the other client passed all four checks."

### Reader

1. A peer can crash a Mirage unikernel by advertising more entries than a shared ring can hold. The patch bounds consumption by the ring’s capacity while accounting for 32-bit index wraparound.

2. In qubes-mirage-firewall, a client qube through the TX ring or the net qube through the RX ring can make the firewall repeatedly consume the same slots until it runs out of memory. Every client behind that firewall loses network access.

3. Both consumers calculate the distance between indices modulo 2^32 and reject impossible distances before touching any slot. They consume exactly the validated number of entries. The other index checks use the same calculation, and the test runner now propagates failures.

4. The calculation matches Xen’s C ring arithmetic and handles legitimate wraparound. Raising `Failure` lets mirage-net-xen use its existing error handling to stop reading the offending ring while continuing to serve other clients.

5. I’d check that both loops use the same producer snapshot they validated, that a completely full ring and legitimate wraparound still work, and that the 31-bit OCaml representation can distinguish all the cases the check promises to reject. I’d also want to see what happens to ordinary traffic when the net qube’s RX ring is stopped.

6. I skimmed these sentences:
   - “No wrap is needed.”
   - “New tests cover Back and Front.”
   - “Written with AI assistance: an AI model found the bug in a code audit, rewrote the patch, the tests and this text, and ran the unit, wraparound and live firewall tests on Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. I’d want to see whether both directions were tested on a live firewall, whether unaffected clients retained connectivity, and which wraparound cases the tests exercised. The explicit gap in 32-bit testing makes the test coverage particularly relevant.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-mirage-shared-memory-ring-PR-46-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The PR adds a check on producer indices supplied by the peer in `Ring.Rpc`. It rejects values that cannot represent a valid ring state.

2. Not stated.

3. `Ring.Rpc` rejects impossible producer indices received from the peer.

4. Not stated.

5. What happens today when the peer supplies an impossible index? How does the check distinguish invalid indices from legitimate counter wraparound? What happens to outstanding requests when the check fails?

6. None. Only the title was visible.

7. Yes. I'd want to see the failure before the fix and confirm that valid wraparound still works. No “Testing and verification” section was visible.
