# Council RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45, round 2 (prose, mirage/shared-memory-ring), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A client qube or the net qube can crash qubes-mirage-firewall and cut off every other client behind it, by writing an impossible producer index into a shared ring. The firewall then runs out of memory and Solo5 aborts." WITH "A client qube or the net qube can write an impossible producer index into a shared ring. qubes-mirage-firewall runs out of memory and Solo5 aborts, cutting off every other client."
- REPLACE "with no check that `prod - cons` is at most the number of ring slots" WITH "without checking whether `prod - cons` exceeds the ring size"
- DELETE "In the firewall the peer is a client qube writing `req_prod`, or the net qube writing `rsp_prod`."
- REPLACE "The 32-bit wraparound cases were not run live (that would take billions of requests); only the unit tests cover them." WITH "We didn't test 32-bit wraparound live."
- REPLACE "I was wrong about the unit tests: they don't take `Ring.Rpc` across 2^32." WITH "Correction: the unit tests don't take `Ring.Rpc` across 2^32."
- REPLACE "Both cases pass with #46: the firewall rejects the bad ring and keeps serving the other client, and the wrap test delivers every request once and in order." WITH "With #46, the firewall rejects the bad ring and keeps serving the other client. The wrap test delivers every request once and in order."

### Reader

1. A peer can supply an invalid producer index that makes the firewall process more entries than the ring holds, eventually exhausting its memory. There's also a separate problem when an honest peer's counter wraps after 2^32 requests.

2. A malicious client qube or net qube can crash `qubes-mirage-firewall`, cutting off network access for every client behind it. With an honest peer, the backend can consume beyond the queued requests at wraparound. The effect on a live firewall in that case is not stated.

3. #46 rejects the invalid ring while keeping the other client connected. It also handles counter wraparound so each request is delivered once, in order. The implementation isn't stated.

4. The ring capacity bounds how many entries can legitimately be pending. Comparing the indices for equality alone doesn't enforce that bound. The text doesn't explain how #46 distinguishes valid wraparound from an invalid index.

5. I'd check that both request and response paths accept a full ring and handle legitimate wraparound. I'd also check how callers handle rejection and whether the wraparound test is included in the regression suite.

6. I skimmed the source references and the following sentences:
   - “Correction: the unit tests don't take `Ring.Rpc` across 2^32.”
   - “Written with AI assistance: AI models found this by code reading, ran the bare-metal and in-process tests, and wrote this text, and nobody re-ran the tests by hand.”

7. There's no “Testing and verification” section. I'd open “Firewall console and innocent client, main and #46” to check that the unaffected client retained connectivity after the firewall rejected the bad ring.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-shared-memory-ring-45/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An impossible producer index from the peer" WITH "The peer's impossible producer index"

### Reader

1. A peer can supply a producer index that falls outside the ring's valid range. This causes qubes-mirage-firewall to crash.

2. The firewall crashes when it encounters an invalid producer index from its peer. Which users or configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. I'd ask how the crash was reproduced, what the firewall should do with an invalid index, and whether the fix handles normal index wraparound correctly.

6. None. I read the entire title.

7. Yes. I'd want to see the crash reproduced and the same case handled safely after the fix. No testing section is visible here.
