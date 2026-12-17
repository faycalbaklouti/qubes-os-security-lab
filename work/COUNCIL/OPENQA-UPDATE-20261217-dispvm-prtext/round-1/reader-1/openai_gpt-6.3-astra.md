1. This is about cleaning up a disposable qube while it’s still starting. The proposed fix makes cleanup wait for startup to finish.

2. Not stated. The title suggests a race but gives no symptom or affected user.

3. `DispVM.cleanup()` waits for an ongoing startup to finish.

4. Not stated.

5. What happens today if cleanup runs during startup? Can cleanup hang if startup fails or is cancelled? Can another startup begin between the wait and cleanup?

6. None. I read the whole title.

7. Yes. I’d look for a test that reproduces the race before the fix and confirms cleanup completes after both successful and failed startup.
