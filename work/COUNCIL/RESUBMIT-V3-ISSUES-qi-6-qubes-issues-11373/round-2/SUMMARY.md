# Council RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 21 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373/round-2/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When the clock qube accepts a time request but never answers, dom0 keeps waiting after the calling qube has given up. Each of these requests leaves one `qrexec-client` process running in dom0, and nothing times it out." WITH "If the clock qube accepts a time request but never answers, one `qrexec-client` per request keeps waiting in dom0 indefinitely after the caller gives up."
- REPLACE "This affects anyone whose clock qube stops answering while other qubes keep asking for the time, for example after resume." WITH "Processes accumulate if qubes keep asking for the time, for example after resume."
- REPLACE "Note the current value of `qubes-prefs clockvm`. Then make the time service in `clock` hang, and make `clock` the clock qube:" WITH "Record `qubes-prefs clockvm`, make the time service in `clock` hang, then set it as the clock qube:"
- REPLACE "Start five time requests at once in `caller`, each giving up after 60 s:" WITH "In `caller`, start five concurrent time requests with a 60 s timeout each:"
- REPLACE "Count the `qrexec-client` processes in dom0 that serve these requests, then count again a minute later:" WITH "Count the matching `qrexec-client` processes in dom0 twice, a minute apart:"
- REPLACE "The second count in step 4 is `0`, because dom0 stops waiting once nobody wants the answer or after a timeout." WITH "The second count is `0`: dom0 stops waiting when the caller gives up or the request times out."
- REPLACE "All five requests in `caller` time out (`exit=124`), but both counts in step 4 are 5:" WITH "All five requests time out (`exit=124`), but both counts are 5:"
- REPLACE "dom0's `qubes.GetDate` hands each request to the running clock qube. It then waits for the answer with no timeout:" WITH "dom0's `qubes.GetDate` forwards each request to the running clock qube and waits without a timeout:"
- REPLACE "Each of these processes also holds dom0 grant pages. I did not test running out of them." WITH "Each process holds dom0 grant pages. I did not test grant exhaustion."
- REPLACE "QubesOS/qubes-core-admin-linux#253 gives the figures and raises dom0's limit, but it is related work and does not fix this." WITH "QubesOS/qubes-core-admin-linux#253 gives the figures and raises dom0's limit but does not fix the wait."
- REPLACE "Log of a run of these steps on Qubes OS 4.3.2 (timeouts and process ages)" WITH "Qubes OS 4.3.2 run: timeouts and process ages"
- REPLACE "The steps, the runner script and the full log are here: PROOF_URL" WITH "Steps, runner script and full log: PROOF_URL"

### Reader

1. If the clock qube stops answering time requests, dom0 keeps a `qrexec-client` running for each request even after the caller times out. Repeated requests leave more processes waiting and holding grant pages.

2. On Qubes OS R4.3, users whose clock qube becomes unresponsive can accumulate waiting processes in dom0, for example after resume. All five test processes were still there a minute after the callers timed out. Grant exhaustion was not tested.

3. QubesOS/qubes-core-admin#1016 adds a timeout to dom0's wait for the clock qube.

4. The forwarding service currently waits without a timeout. Bounding that wait lets dom0 release resources even when the clock qube never answers. Raising the grant limit alone leaves the processes waiting.

5. What timeout does the fix use? Does it also handle the caller disconnecting before that timeout? I'd check that the five processes disappear with the fix and that normal time requests still succeed after resume.

6. “Neither PR has shipped yet.”

   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Qubes OS 4.3.2 run: timeouts and process ages” to see how long the processes were observed waiting. The visible counts establish that they survived another minute, but not that they waited indefinitely.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11373/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Time requests that the clock qube never answers" WITH "Unanswered time requests to the clock qube"

### Reader

1. This reports a process cleanup bug in dom0. When the clock qube doesn't answer a time request, processes associated with that request keep running.

2. Processes remain running in dom0 on systems where the clock qube fails to answer. The impact on users is not stated.

3. Not stated.

4. Not stated.

5. Do the processes accumulate with each unanswered request? How long do they survive? Does the fix preserve normal time synchronization when the clock qube responds slowly?

6. None.

7. Yes. I'd want to see the process counts before and after repeated unanswered requests, and a successful time synchronization after the clock qube recovers. No testing section is visible in the title.
