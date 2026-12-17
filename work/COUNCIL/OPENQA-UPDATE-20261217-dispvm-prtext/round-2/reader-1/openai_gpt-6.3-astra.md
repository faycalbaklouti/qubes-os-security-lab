1. This addresses a race between starting a disposable and cleaning it up. Cleanup should wait for startup to finish.

2. Not stated. The title doesn't say what happens if cleanup runs during startup or who encounters it.

3. `DispVM.cleanup()` waits for an ongoing startup to finish.

4. Not stated.

5. I'd check whether cleanup can deadlock when startup fails and triggers cleanup itself, and whether concurrent cleanup requests still remove the disposable exactly once.

6. None. There's only a title.

7. Yes. I'd want to see the race reproduced and the failed-start case tested. No testing section is visible here.
