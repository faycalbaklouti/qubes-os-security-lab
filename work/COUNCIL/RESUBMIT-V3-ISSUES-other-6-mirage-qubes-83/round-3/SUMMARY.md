# Council RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83, round 3 (prose, mirage/mirage-qubes), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 27 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A unikernel that reads several lines from a qrexec stream gets only empty strings after the first line, and every clipboard paste from dom0 into a GUI unikernel is rejected." WITH "A unikernel reads only empty strings after the first line of a qrexec stream. GUI unikernels reject every clipboard paste from dom0."
- REPLACE "Two more bugs raise an exception on a malformed QubesDB, GUI or qrexec message, so I'd rate them low priority." WITH "Two more bugs raise exceptions on malformed messages, so I'd rate them low priority."
- DELETE "Every paste from dom0 into a unikernel using the GUI protocol is lost."

### Reader

1. This reports four bugs in mirage-qubes: two that break normal qrexec and clipboard use, and two that raise exceptions on malformed messages. It points to #84 for the proposed fixes and #85 for the remaining design questions.

2. Unikernels reading multiple lines from a qrexec stream get empty strings after the first line. GUI unikernels can't receive clipboard pastes from dom0. A malformed QubesDB path or negative message length can also raise an exception. In the qrexec case, that can terminate the connection or the unikernel.

3. The author proposes three small fixes and a length check in #84. The exact changes are not stated.

4. The report explains the causes of all four bugs. Why the proposed fixes take their particular form is not stated.

5. I'd check that consecutive reads preserve legitimate blank lines, that clipboard decoding matches what gui-daemon sends, and that malformed messages fail cleanly across all three protocols. I'd also ask whether any of the decisions left to #85 affect the correctness of #84.

6. I would have skimmed these sentences:
   - “There is no workaround.”
   - “Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Lines from a test unikernel built against main, on bare-metal Qubes OS 4.3.2” to see which failures were reproduced through normal use and which required deliberately malformed messages.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports several parsing bugs in mirage-qubes. They involve `read_line`, clipboard data, QubesDB paths and message lengths.

2. Not stated. The title identifies the affected code but gives no failure symptoms or affected users.

3. Not stated.

4. Not stated.

5. I'd ask for a failing input and the expected and actual behavior for each bug. Do they share a cause, or should we track them separately?

6. None. I read the whole title.

7. No. There's no “Testing and verification” section in the supplied text.
