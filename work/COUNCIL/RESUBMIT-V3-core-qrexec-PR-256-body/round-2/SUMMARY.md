# Council RESUBMIT-V3-core-qrexec-PR-256-body, round 2 (prose, QubesOS/qubes-core-qrexec), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 17 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 22 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-PR-256-body/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the calling qube gets no reply and waits until it gives up." WITH "the calling qube waits for a reply until it gives up."
- REPLACE "The daemon now counts the signal as exit status 128 + signal, as libqrexec/process_io.c does, and frees the slot." WITH "The daemon now uses exit status 128 + signal, as libqrexec/process_io.c does, and frees the slot."
- REPLACE "It refuses a call that wasn't answered, and if the handler had already answered, it logs the exit status instead." WITH "It refuses unanswered calls. If the handler already replied, it logs the exit status instead."
- REPLACE "With all 256 slots in use that slot is one past the end of `policy_pending`." WITH "When all 256 slots are full, that slot is past the end of `policy_pending`."
- REPLACE "I ran both fixes end to end on Qubes OS 4.3.2, built on v4.3.15 as the dom0 RPM, next to the official 4.3.15 daemon and a build with both fixes reverted, with one throwaway qube under each daemon." WITH "I tested three daemons end to end on Qubes OS 4.3.2, each with a throwaway qube: official 4.3.15, v4.3.15 built as a dom0 RPM with both fixes, and that build with both fixes reverted."
- REPLACE "For an unmatched MSG_SERVICE_CONNECT, stock logged an empty ident and the patched daemon logged the ident sent." WITH "For an unmatched connection, stock logged an empty ident and the patched daemon logged the client's ident."
- REPLACE "Dom0's grant limit stopped pending `ask` calls at about 30, short of the 256 needed to reproduce the read past the array." WITH "Dom0's grant limit capped pending `ask` calls at about 30, below the 256 needed for the read past the array."

### Reader

1. This fixes two bugs in how the qrexec daemon handles pending policy requests. One leaves a request hanging and its slot occupied; the other reads past the end of the pending request array when logging an unmatched connection.

2. A calling qube waits until timeout if a dom0 process kills its policy handler before it replies. The daemon also logs the wrong identifier for an unmatched connection from dom0 and reads out of bounds if all 256 slots are occupied.

3. The daemon handles signal deaths like other child exits, frees the slot, and refuses unanswered calls. If the handler already replied, it only logs the exit status. For unmatched connections, it logs the identifier supplied by the client.

4. The exit status follows the existing convention in `libqrexec/process_io.c`. The client's identifier is already checked for NUL termination and belongs to the connection being logged.

5. I'd check that killing a handler after it replies cannot cause a second response, that freed slots are reusable, and that the unmatched connection test covers all 256 slots occupied. I'd also ask whether the two fixes are in separate commits so they can be backported independently.

6. “Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.”

7. Yes. I'd want to see whether the live tests covered both timings of the handler's death and whether the full-array test actually detected the out-of-bounds read before the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-PR-256-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This fixes how the daemon tracks policy handlers. It reclaims slots when handlers are killed and logs identifiers it can't match.

2. Killed policy handlers leave slots occupied. Who is affected and what happens when slots run out are not stated.

3. The daemon frees slots for killed policy handlers and logs unmatched identifiers.

4. Not stated.

5. I'd check that the daemon frees each slot exactly once, that a late response can't affect a reused slot, and whether unmatched identifiers can flood the log.

6. None. I read the whole title.

7. Yes. I'd want to see that killing handlers no longer exhausts the available slots and that subsequent requests still succeed. No testing section was visible in the supplied text.
