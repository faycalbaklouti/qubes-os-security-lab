1. This adds an integration test for a race in the Linux kernel’s deferred grant cleanup. The race can trigger a warning that panics qubes configured to panic on the first warning.

2. The reclaim timer can free a grant before the kernel counts it, leaving the counter at -1 and triggering a warning. Qubes with `kernel.warn_limit=1`, including Whonix qubes, panic.

3. The test runs two qubes that share grants, limits the freeing qube to 5% of a CPU and checks its kernel log for the warning after three minutes. The kernel fix is separate, in QubesOS/qubes-linux-kernel#1438.

4. The CPU cap gives Xen a chance to deschedule the freeing qube between adding a grant to the list and counting it, making the race more likely.

5. How reliably does the test fail on unfixed kernels? Can it pass if either helper fails or the freeing qube panics before the log is collected? Has it passed on a fixed 6.18 kernel as well as 7.3? I’d also check that the test infrastructure has the fixed kernels before merging.

6. “Both qubes run a new program from tests-data.”

   “Written with AI assistance: Claude Opus 5.5 wrote the test and this description and ran every test run, GPT 6.3 Astra and Gemini 4 Neon reviewed the test, GPT 6.3 Astra reviewed this description, and nothing was checked by hand.”

7. Yes. The test depends on scheduling, so I’d want to see how consistently it reproduces the warning across runs and whether the fixed kernels pass every time.
