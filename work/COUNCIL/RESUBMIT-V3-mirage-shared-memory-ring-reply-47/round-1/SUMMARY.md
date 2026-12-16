# Council RESUBMIT-V3-mirage-shared-memory-ring-reply-47, round 1 (reply, mirage/shared-memory-ring), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-47.txt: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 36 s |
| reader reply-47.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-47.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-mirage-shared-memory-ring-reply-47/round-1/cut-reply-47.txt` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I ran everything on f1f4c823." WITH "I tested f1f4c823."
- REPLACE "Against main's ring.ml, the test binary loops until a 120 s timeout kills it, so the new tests catch the bug." WITH "Against main's ring.ml, the new tests catch the bug: the binary loops until the 120 s timeout."
- REPLACE "The 2^32 wraparound program from #45:" WITH "#45's 2^32 wraparound program:"
- REPLACE "On consuming nothing vs raising, here is only what the runs showed. Neither approach crashed the firewall." WITH "In these runs, the firewall stayed up whether it consumed nothing or raised an exception."
- REPLACE "With #47 the firewall printed nothing on its console, and the hostile peer's ring just stopped." WITH "With #47 the firewall's console stayed silent and the hostile peer's ring stopped."
- REPLACE "a `Failure` that named the ring and the bad index" WITH "a `Failure` naming the ring and the bad index"
- DELETE "One separate thing: "
- REPLACE "Against #46's ring.ml the tests report 4 errors and 2 failures, and the run still exits 0." WITH "Against #46's ring.ml, `dune runtest` exits 0 despite 4 errors and 2 failures."
- REPLACE "Those failures are expected, because the tests check that nothing is consumed." WITH "The failures are expected: the tests require that nothing be consumed."

### Reader

1. The author tested #47 against the cases from #45 and #46. It handles index wraparound and keeps the Mirage firewall running when a peer supplies an invalid ring index. Unlike #46, it does so without logging an exception.

2. A client or net qube can crash the Mirage firewall by supplying an invalid producer index. Other clients using that firewall lose connectivity. The new tests also hang on main, and the test runner can report success despite failures.

3. #47 consumes nothing when it encounters an invalid index. The affected ring stops, but the firewall keeps running. The wraparound test completes with every response in order.

4. The reply shows that consuming nothing and raising an exception both kept the firewall running. Why prefer the silent behavior is not stated.

5. I'd check whether the ring can resume if the peer supplies a valid index again, whether silent failure makes diagnosis harder, and whether #47 fixes the test runner's exit status. I'd also want the actual proof link in place of `PROOF_URL`.

6. I would have skimmed these sentences:
   - “In these runs, the firewall stayed up whether it consumed nothing or raised an exception.”
   - “That log line is the only difference I saw.”
   - “Written with AI assistance (tests run and reply written by Claude Opus 5.5).”

7. There is no “Testing and verification” fold in the rendered reply. If there were one, I'd open it to check the test results directly, particularly because the test runner can exit successfully with failing cases.
