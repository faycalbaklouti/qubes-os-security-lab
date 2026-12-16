1. If the clock qube stops answering time requests, dom0 keeps a `qrexec-client` running for each request even after the caller times out. Repeated requests leave more processes waiting and holding grant pages.

2. On Qubes OS R4.3, users whose clock qube becomes unresponsive can accumulate waiting processes in dom0, for example after resume. All five test processes were still there a minute after the callers timed out. Grant exhaustion was not tested.

3. QubesOS/qubes-core-admin#1016 adds a timeout to dom0's wait for the clock qube.

4. The forwarding service currently waits without a timeout. Bounding that wait lets dom0 release resources even when the clock qube never answers. Raising the grant limit alone leaves the processes waiting.

5. What timeout does the fix use? Does it also handle the caller disconnecting before that timeout? I'd check that the five processes disappear with the fix and that normal time requests still succeed after resume.

6. “Neither PR has shipped yet.”

   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Qubes OS 4.3.2 run: timeouts and process ages” to see how long the processes were observed waiting. The visible counts establish that they survived another minute, but not that they waited indefinitely.
