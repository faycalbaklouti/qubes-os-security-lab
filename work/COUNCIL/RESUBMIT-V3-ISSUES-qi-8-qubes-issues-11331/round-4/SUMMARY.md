# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/round-4/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "its error line shows an ident left over from another call." WITH "it logs another call's ident."
- REPLACE "The ident comes from where the search stopped in the table of pending calls" WITH "The log uses the ident where the pending call search stopped"
- REPLACE ", as shown only with a UBSan harness built around R4.3's actual qrexec-daemon.c" WITH ". Only a UBSan harness using R4.3's qrexec-daemon.c showed this"
- REPLACE "Fix: QubesOS/qubes-core-qrexec#256 (also fixes #11399). The fix logs the received ident." WITH "QubesOS/qubes-core-qrexec#256 logs the received ident and also fixes #11399."

### Reader

1. When qrexec-daemon rejects an unmatched connection request, it logs the wrong identifier. The same logging error can read past the pending call table when it's full, though that was only reproduced in a sanitizer harness.

2. Anyone diagnosing a rejected connection in dom0 can mistake an unrelated call for the rejected one. The reported log showed `SOCKET15` instead of `UNMATCHED`.

3. QubesOS/qubes-core-qrexec#256 logs the identifier received in the connection request.

4. The received identifier belongs to the rejected request. The table entry where the search stopped may belong to another call or lie past the end of the table.

5. I'd check that the received identifier is safe to log, that the reproducer produces the expected message after the fix, and that valid connections still work. I'd also ask for the missing `PROOF_URL` link.

6. “Complete output on PROOF_URL.”

   “Written with AI assistance: an AI found the bug, ran the steps and wrote this text, but no person re-ran them.”

7. There's no “Testing and verification” section here. I'd open “Stock qrexec-daemon 4.3.15 in dom0” to see the actual log line and confirm which identifier appeared.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a logging bug in `qrexec-daemon`. When it can't match a pending call, it logs the wrong identifier.

2. The log contains an incorrect identifier. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which identifier should the daemon log, which one does it log instead, and does the mismatch affect anything beyond the log?

6. None.

7. Yes. I'd want to see the expected and actual identifiers for an unmatched call. No testing section is visible in the supplied text.
