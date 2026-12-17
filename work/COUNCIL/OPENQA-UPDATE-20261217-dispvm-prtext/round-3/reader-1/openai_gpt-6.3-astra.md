1. The PR addresses a race between starting a disposable qube and cleaning it up. Cleanup should wait for startup to finish.

2. not stated

3. `DispVM.cleanup()` waits for any startup already in progress to finish.

4. Not stated.

5. Can cleanup deadlock if startup fails and calls cleanup itself? Does cleanup still remove the disposable qube after a failed or cancelled startup?

6. None.

7. Yes. I’d look for a test that reproduces the race and checks both successful and failed startup. No such section is visible in the supplied text.
