# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 135 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 29 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When qrexec-daemon rejects a connect message that matches no pending call, its error line names a different call from the one it rejected." WITH "When qrexec-daemon rejects a connect message that matches no pending call, its error line names another call."
- REPLACE "The ident it prints is one left over in its table of pending calls, so the log is misleading." WITH "It prints an ident left over in its table of pending calls."
- REPLACE "In dom0, as the normal dom0 user, with sys-firewall running:" WITH "As the normal dom0 user, with sys-firewall running:"
- DELETE "The line names UNMATCHED: "
- REPLACE "The line named SOCKET15 in my run, and any ident other than UNMATCHED shows the bug." WITH "My run logged SOCKET15. Any ident other than UNMATCHED shows the bug."
- REPLACE "The line prints the ident of the table entry where the search stopped, not the ident it received" WITH "The daemon logs the ident where the table search stopped instead of the received ident"
- REPLACE "With all 256 slots of the table in use, building the line also reads one entry past the end of the table. I showed this only with a UBSan harness built around the real qrexec-daemon.c of R4.3" WITH "With all 256 slots in use, logging the error reads one entry past the table, as shown only with a UBSan harness built around R4.3's actual qrexec-daemon.c"
- REPLACE "With it, the line names the ident the daemon received." WITH "The fix logs the received ident."

### Reader

1. `qrexec-daemon` logs the wrong connection identifier when it rejects a request that matches no pending call. If the pending-call table is full, the same error path reads past the end of the table, though that was demonstrated only in a UBSan harness.

2. Anyone troubleshooting a rejected connection in dom0 can be misled into investigating an unrelated call. The report says only dom0 processes can reach the socket.

3. The fix logs the identifier from the received message.

4. The failed search leaves no matching table entry to read. The received message already contains the identifier the error should report.

5. I’d check that the received identifier is safe to print, that the same reproducer logs `UNMATCHED` after the fix, and that the full-table UBSan test passes. I’d also ask what establishes that the full-table case is unreachable on a default dom0 beyond the observed grant limit in one run.

6. “Any ident other than UNMATCHED shows the bug.”

   “Complete output on PROOF_URL.”

   “Written with AI assistance: an AI found the bug, ran the steps and wrote this text, but no person re-ran them.”

7. There’s no “Testing and verification” section here. I’d open “Stock qrexec-daemon 4.3.15 in dom0” to see the actual error line, then look at the linked PR for the post-fix results.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The issue concerns how `qrexec-daemon` reports an unmatched call. It logs the wrong identifier when it can't find a matching pending call.

2. The log contains the wrong identifier. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which identifier does it log, which should it log, and does the mismatch affect anything beyond the log message?

6. None. I read the entire title.

7. Yes, to compare the expected and logged identifiers in a real example. No testing section is visible here.
