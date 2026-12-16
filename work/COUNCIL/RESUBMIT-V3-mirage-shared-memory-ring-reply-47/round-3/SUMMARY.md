# Council RESUBMIT-V3-mirage-shared-memory-ring-reply-47, round 3 (reply, mirage/shared-memory-ring), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-47.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 31 s |
| reader reply-47.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-47.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-mirage-shared-memory-ring-reply-47/round-3/cut-reply-47.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, #47 fixes every case from #45 and #46 that I have. I tested f1f4c823." WITH "Yes, #47 (f1f4c823) fixes all my test cases from #45 and #46."
- REPLACE "Against main's ring.ml, the new tests catch the bug: the binary loops until the 120 s timeout." WITH "Against main's ring.ml, the test binary loops until the 120 s timeout."
- REPLACE "On main, the firewall crashes the same way. With #47 it keeps running." WITH "Same crash on main. With #47 it stays up."
- REPLACE "In both cases the firewall's CPU time stayed at 0.1 s over ten seconds, so it isn't spinning." WITH "Neither case spun: the firewall's CPU time stayed at 0.1 s for ten seconds."
- REPLACE "In these runs, the firewall stayed up whether it consumed nothing or raised an exception. With #47 the firewall's console stayed silent." WITH "The firewall stayed up with both approaches. With #47 it consumed nothing and logged nothing."
- REPLACE "lwt_test calls `run_test_tt`, which doesn't set the exit code, so a failing case doesn't fail `dune runtest`." WITH "lwt_test calls `run_test_tt`, which doesn't set the exit code."
- REPLACE "The failures are expected: the tests require that nothing be consumed." WITH "The failures are expected: the tests expect no consumption."
- REPLACE "All logs are here: PROOF_URL" WITH "Full logs: PROOF_URL"

### Reader

1. The author confirms that #47 fixes all their reproductions from #45 and #46, including index wraparound and invalid producer indices. They also compare how #47 and #46 handle invalid indices and flag a problem with the test runner.

2. A client qube or the net qube can crash the Mirage firewall by supplying an invalid ring index, disrupting service for other clients. The test binary also hangs on main, and the test runner can report success despite errors and failures.

3. #47 leaves invalid ring entries unconsumed without logging an error. The firewall stays up without spinning, and valid requests and responses remain in order across the 32-bit wraparound.

4. Not stated. The reply shows that both approaches keep the firewall running but doesn't explain why silently ignoring invalid indices is preferable to reporting them.

5. I'd check whether the ring resumes processing when the peer supplies a valid index again, whether silent rejection is intentional, and whether the test runner can reliably fail CI. I'd also want to know whether the untested block rings and 32-bit builds need coverage before merging.

6. I would have skimmed these sentences:
   - “Same crash on main.”
   - “With #47 it stays up.”
   - “The firewall stayed up with both approaches.”
   - “Written with AI assistance (tests run and reply written by Claude Opus 5.5, cut for length by GPT 6.3 Astra).”

7. There's no “Testing and verification” fold in the rendered reply. I'd open the full logs to check the test results independently because the runner can exit successfully despite failures. The full-log link still reads `PROOF_URL`.
