1. The USB attachment cache can point dom0 at the wrong qube and get out of sync with the actual device state. This PR restores the cache and fixes both problems.

2. Users running `qvm-usb detach` can get a failure because the cache identifies the frontend as the backend. After a failed attach or detach, the device list can show the opposite of the actual attachment state.

3. It reverts `9d4e53d`, uses the cached backend for detach requests and device descriptions, and restores the previous cache entry when a qrexec service fails.

4. Dom0 needs the backend to send detach requests and read device descriptions. Restoring the entry on failure undoes the premature cache update. Why restore the cache rather than leave it reverted is not stated.

5. I'd check why the cache was reverted originally, whether these fixes address every reason for that revert, and whether rollback preserves other entries in the port map. I'd also check successful attach and detach alongside both failure cases.

6. I would have skimmed:
   > The first commit reverts 9d4e53d to restore fbe494a unchanged.

   > Two fixes follow.

   > Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.

7. Yes. I'd want to see whether the restored cache reproduces all three failures before the fixes and whether the final version passes those cases on a live Qubes system.
