# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 30 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 30 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube calls a qrexec service, and the service name plus argument is longer than about 4 KiB. The call is refused, and the qube's qrexec-daemon in dom0 exits." WITH "A qube's qrexec call is refused if the service name plus argument exceeds about 4 KiB, and its qrexec-daemon in dom0 exits."
- REPLACE "After that, dom0 can't reach the qube over qrexec until the qube is restarted." WITH "dom0 can't reach the qube over qrexec until the qube restarts."
- REPLACE "All commands run in a dom0 terminal." WITH "Run these commands in dom0:"
- REPLACE "Create two qubes and start them:" WITH "Create and start two qubes:"
- REPLACE "Call the service from caller, first with a short argument, then with a 4500-byte one:" WITH "From caller, call the service with a short argument, then with 4500 bytes:"
- REPLACE "Step 4 prints `ok`, so caller still has working qrexec whatever happens to the long call." WITH "Step 4 prints `ok` regardless of the long call's outcome."
- REPLACE "I think this is the daemon reading the whole service request with one `libvchan_recv()` and exiting when that read fails. The read fails for any request larger than the 4 KiB control vchan ring:" WITH "The daemon reads the whole service request with one `libvchan_recv()` and exits if it fails. The read fails for requests larger than the 4 KiB control vchan ring:"
- REPLACE "It fails only when the qube starts the call. Commands longer than 4 KiB sent from dom0 to a qube (5 KB to 60 KB) worked in my tests." WITH "Only calls initiated by a qube fail this way. Commands from dom0 to a qube worked in tests from 5 KB to 60 KB."
- REPLACE "After the restart, `qvm-run -p caller 'echo ok'` prints `ok`." WITH "Step 4 then prints `ok`."
- REPLACE "After this, no qrexec-daemon process is left for caller." WITH "No qrexec-daemon process remains for caller."

### Reader

1. A long qrexec service argument can take down the calling qube's qrexec daemon in dom0. The proposed fix transfers control messages in chunks so they can exceed the ring's capacity.

2. On Qubes R4.3 with qrexec 4.3.15, a qube that initiates a call with a service name and argument exceeding about 4 KiB loses qrexec connectivity. Users can't run commands in that qube from dom0 until they restart it.

3. QubesOS/qubes-core-qrexec#261 changes both sending and receiving to transfer control messages in chunks.

4. The daemon currently tries to receive the entire request in one operation. That fails when the request exceeds the 4 KiB control ring, and the daemon exits.

5. I'd check whether the long call succeeds after the fix, whether subsequent calls still work, and whether short calls and existing clients remain compatible. I'd also ask for the unresolved `PROOF_URL` to be replaced.

6. I would have skimmed these sentences:
   - “Calls with short arguments work.”
   - “Step 4 then prints `ok`.”
   - “Written with AI assistance: an AI agent ran the steps on a Qubes OS 4.3.2 test system and wrote this text; no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open “Decisive lines of the run on Qubes OS 4.3.2” to see whether it shows the long call's result and the caller's continued connectivity after the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A qrexec call with a long service argument leaves a qube without qrexec. The failure appears to affect subsequent calls as well.

2. The affected qube loses qrexec. Whether it’s the calling or receiving qube is not stated.

3. Not stated.

4. Not stated.

5. How long must the argument be? Which qube loses qrexec, and what restores it? Does the fix reject the offending call while keeping subsequent calls working?

6. None.

7. Yes, to see the failure reproduced and confirm that a normal call still works afterward. No such section is visible in the supplied text.
