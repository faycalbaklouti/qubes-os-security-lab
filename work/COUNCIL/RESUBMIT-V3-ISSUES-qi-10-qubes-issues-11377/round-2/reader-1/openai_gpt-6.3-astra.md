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
