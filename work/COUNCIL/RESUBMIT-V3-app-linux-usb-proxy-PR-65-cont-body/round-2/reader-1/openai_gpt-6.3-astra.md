1. This brings back the USB attachment cache with fixes for two problems. Cached devices pointed to the wrong backend, and failed attach or detach operations left the cache out of sync with the actual attachments.

2. The text describes what went wrong with the reverted cache: `qvm-usb detach` failed, and users could see devices listed as attached when they weren't, or missing when they were still attached. What goes wrong today with the cache reverted is not stated.

3. The change restores the cache, uses the cached backend for detach requests and device descriptions, and rolls back cache changes when the qrexec service fails.

4. Using the correct backend and rolling back failed operations makes sense. Why restore the cache in the first place, or update it before calling qrexec, is not stated.

5. I'd ask what problem restoring the cache solves. I'd also check that a failed operation restores the previous attachment state, that concurrent operations don't overwrite one another, and that normal attach and detach still work.

6. I would have skimmed these two sentences:

   > This restores fbe494a (reverted in 9d4e53d) with two fixes.

   > Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.

7. Yes. Since the original change was reverted, I'd want to see both failures reproduced with the original cache restored, corrected with this PR, and normal USB use checked on a live system.
