1. **What is this about?** A compromised qube can keep listening after the user revokes microphone access. A slow reader can block the audio daemon from processing the detach request even though the tray and `qvm-device` show the microphone as detached.

2. **What goes wrong today, and for whom?** Users who grant microphone access to a compromised qube with dom0 as its audio qube can have private conversations recorded after detaching the microphone. The test captured all five seconds of sound played after detachment.

3. **What does the change do?** QubesOS/qubes-gui-daemon#198 makes audio writes nonblocking so the daemon can process the detach request immediately.

4. **Why this approach?** The blocking write prevents the daemon from acting on the QubesDB change that revokes microphone access. Nonblocking writes let it process that change independently of how quickly the guest reads.

5. **What would you check or ask before merging?** I'd check that the fix prevents both continued recording and delivery of audio recorded while detached upon reattachment. I'd also check whether normal recording still works without audible dropouts.

6. **Which sentences would I have skipped?**
   - “The qube controls its read rate.”
   - “Reading slowly is enough.”
   - “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. **Would I open “Testing and verification”?** There's no section with that title. I'd open the proof page because the visible text establishes the bug but doesn't give the results with the fix applied.
