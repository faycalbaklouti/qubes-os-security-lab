# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377/round-3/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Run these commands in dom0:" WITH "In dom0:"
- REPLACE "Add a test service to target and allow caller to call it:" WITH "Add a test service to target and grant caller access:"
- REPLACE "From caller, call the service with a short argument, then with 4500 bytes:" WITH "From caller, try a short argument, then 4500 bytes:"
- REPLACE "The long call is refused, caller's qrexec-daemon exits, and step 4 fails with `connect /var/run/qubes/qrexec.caller: No such file or directory`." WITH "The long call is refused, caller's qrexec-daemon exits, and step 4 reports a missing socket."
- REPLACE "Cause: The daemon reads the whole service request with one `libvchan_recv()` and exits if it fails. The read fails for requests larger than the 4 KiB control vchan ring:" WITH "Cause: The daemon reads the whole request with one `libvchan_recv()`. For requests larger than the 4 KiB control vchan ring, the read fails and the daemon exits:"
- REPLACE "Scope: The failure occurs when a qube starts the call. Commands from dom0 to a qube worked in tests from 5 KB to 60 KB." WITH "Scope: The qube initiates the failing call. In tests, 5 KB to 60 KB commands from dom0 to a qube worked."
- REPLACE "Workaround: Restart the qube with `qvm-shutdown --wait caller; qvm-start caller`. Step 4 then prints `ok`." WITH "Workaround: `qvm-shutdown --wait caller; qvm-start caller`. Step 4 then prints `ok`."

### Reader

1. A long qrexec request from a qube can terminate that qube's qrexec daemon in dom0. Subsequent qrexec calls to the qube fail until it restarts.

2. Users whose qubes make calls with a combined service name and argument exceeding about 4 KiB lose qrexec connectivity to the calling qube. Even an unrelated `qvm-run` command then fails with a missing socket.

3. QubesOS/qubes-core-qrexec#261 sends and receives control messages in chunks.

4. The control ring holds only 4 KiB. Reading a larger request in one operation fails, whereas chunking lets the request cross the ring in parts.

5. I'd check that the original reproducer leaves the daemon running after the fix, that short calls still work, and that mixed versions of the daemon and agent remain compatible. I'd also ask for the missing `PROOF_URL` link.

6. I skimmed these sentences:
   - “Calls with short arguments work.”
   - “Scope: The qube initiates the failing call.”
   - “Written with AI assistance: an AI agent ran the steps on a Qubes OS 4.3.2 test system and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered text. I'd open “Decisive lines of the run on Qubes OS 4.3.2” to confirm the daemon exits and the subsequent command fails.
