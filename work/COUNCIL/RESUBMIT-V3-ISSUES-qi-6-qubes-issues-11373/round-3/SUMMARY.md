# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 70 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "dom0 keeps waiting for the answer after the caller gives up, with no timeout." WITH "dom0 waits indefinitely after the caller gives up."
- REPLACE "Processes accumulate if qubes keep asking for the time, for example after resume." WITH "Processes accumulate with repeated requests, for example after resume."
- REPLACE "The second count is `0`: dom0 stops waiting when the caller gives up or the request times out." WITH "dom0 stops waiting when the caller gives up or the request times out, so the second count is `0`."
- REPLACE "Each process holds dom0 grant pages. I did not test grant exhaustion." WITH "Each process holds dom0 grant pages. I didn't test exhaustion."

### Reader

1. A clock qube that accepts time requests but never replies leaves dom0 waiting even after the callers time out. Repeated requests accumulate `qrexec-client` processes in dom0.

2. Users whose clock qube stops responding can accumulate one process per time request, including requests after resume. Each process holds dom0 grant pages. Resource exhaustion wasn't tested.

3. QubesOS/qubes-core-admin#1016 adds a timeout to dom0's wait for the clock qube.

4. The forwarding service currently waits without a timeout. Bounding that wait addresses the cause, whereas raising the grant limit only increases how many outstanding requests dom0 can accommodate.

5. What timeout does the fix use, and why? I'd check that all five processes disappear after it expires, that repeated requests don't accumulate processes, and that a slow but responsive clock qube still works.

6. I would skim these sentences:
   - “To clean up, run `qvm-kill clock caller`, set `clockvm` back to the value from step 2, then run `qvm-remove -f clock caller`.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Qubes OS 4.3.2 run: timeouts and process ages” to see how long the processes survived beyond the caller timeout. The visible counts already establish that they persisted for at least another minute.
