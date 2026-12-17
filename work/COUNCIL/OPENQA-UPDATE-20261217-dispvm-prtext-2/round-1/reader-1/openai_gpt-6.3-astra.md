1. This is about the interaction between starting and cleaning up a disposable qube. It proposes making cleanup wait for an ongoing start to finish.

2. Not stated.

3. `DispVM.cleanup()` waits for a start already in progress.

4. Not stated.

5. What happens today if cleanup runs during startup? Does cleanup still complete if startup fails or is cancelled? Is there a regression test that reproduces the race?

6. None. The title is the only text.

7. Yes, to see how the race was reproduced and whether cleanup succeeds after both successful and failed starts. No testing section is visible in the supplied text.
