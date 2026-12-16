# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 17 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 23 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When qrexec-daemon rejects a connect message that matches no pending call, its error line names another call. It prints an ident left over in its table of pending calls." WITH "When qrexec-daemon rejects a connect message that matches no pending call, its error line shows an ident left over from another call."
- REPLACE "The line named SOCKET15 in my run, not UNMATCHED." WITH "The line named SOCKET15 in my run."
- REPLACE "The daemon logs the ident where the table search stopped instead of the received ident" WITH "The ident comes from where the search stopped in the table of pending calls"

### Reader

1. When qrexec-daemon rejects a connection it wasn't expecting, it logs the wrong connection identifier. The same lookup can read past the end of the pending-call table when it's full, but that was demonstrated only in a test harness.

2. Anyone troubleshooting rejected connections in dom0 can be misled by a log entry naming an unrelated call. The reported run logged `SOCKET15` instead of `UNMATCHED`.

3. The linked fix logs the identifier received in the rejected message.

4. The received message contains the identifier the error should report. When the lookup fails, the position where the search stopped doesn't identify the rejected call.

5. I'd check that the received identifier is safe to print, that the reproducer logs `UNMATCHED` after the fix, and that the full-table test passes under UBSan. I'd also ask for the missing `PROOF_URL` link.

6. I would have skimmed these sentences:
   - “With all 256 slots in use, logging the error reads one entry past the table, as shown only with a UBSan harness built around R4.3's actual qrexec-daemon.c ([log line](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d08b4e70e70ce016d394147f46375d355789beed/verification/verified-patches/userspace-c/11331a-qrexec-build-and-test.log#L206)).”
   - “Written with AI assistance: an AI found the bug, ran the steps and wrote this text, but no person re-ran them.”

7. There is no “Testing and verification” section. I'd open “Stock qrexec-daemon 4.3.15 in dom0” to see the actual error line and confirm which identifier the daemon logged.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports a minor logging bug in `qrexec-daemon`. When the daemon can't match a pending call, it logs the wrong identifier.

2. The log contains the wrong identifier. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which identifier should the daemon log, and what does it log instead? Does the mismatch affect only the diagnostic message?

6. None.

7. Yes. I'd want to see the incorrect and expected log entries for the same unmatched call. No testing section is visible here.
