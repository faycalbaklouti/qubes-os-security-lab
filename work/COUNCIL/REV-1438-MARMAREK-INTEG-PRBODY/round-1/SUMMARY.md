# Council REV-1438-MARMAREK-INTEG-PRBODY, round 1 (prose, QubesOS/qubes-core-admin), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-body.r1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 40 s |
| reader pr-body.r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-body.r1.md

Cut text: `/srv/lanes/council/REV-1438-MARMAREK-INTEG-PRBODY/round-1/cut-pr-body.r1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When a qube frees a grant that another qube still maps, the kernel puts the grant on a deferred list, and a reclaim timer frees it once the other qube unmaps it." WITH "The kernel defers freeing a grant until the other qube unmaps it."
- REPLACE "Kernels without the fix count the entry only after dropping the list lock, so the timer can free it and decrement the counter first." WITH "Unpatched kernels count the entry after dropping the list lock, so the reclaim timer can free it and decrement the counter first."
- REPLACE "This adds the test you asked for on QubesOS/qubes-linux-kernel#1438. It starts two qubes without a net qube." WITH "The test requested in QubesOS/qubes-linux-kernel#1438 starts two qubes without a net qube."
- REPLACE "One of them frees 16384 grants that the other still maps, just before the reclaim timer runs." WITH "One frees 16384 grants that the other still maps just before the reclaim timer runs."
- REPLACE "After three minutes of this, the test fails if the freeing qube's kernel log has the warning." WITH "After three minutes, the test fails if the freeing qube's kernel log contains the warning."
- REPLACE "The program that runs in both qubes is a new file in tests-data." WITH "Both qubes run a new program from tests-data."
- REPLACE "The test fails on the current 6.18 and 7.3 VM kernels, so I think it should go in only after that fix reaches the kernels the tests run on." WITH "The test fails on the current 6.18 and 7.3 VM kernels, so it should merge only after the test kernels get the fix from QubesOS/qubes-linux-kernel#1438."
- REPLACE "I used the files from this branch on the 4.3.53 test harness, through a small wrapper that sets the VM kernel. The harness also needed two small changes, which are described on the proof page." WITH "I ran this branch's files on the 4.3.53 test harness with a wrapper that sets the VM kernel. The proof page describes the two required harness changes."
- REPLACE "Each kernel got five runs, and each run took a little over three minutes:" WITH "Each run took just over three minutes:"
- REPLACE "A cycle is one free of the 16384 grants." WITH "Each cycle frees 16384 grants."
- REPLACE "The test skips when kernel.kptr_restrict=2, so it skips on Whonix and Kicksecure templates." WITH "The test skips when kernel.kptr_restrict=2, as on Whonix and Kicksecure templates."
- REPLACE "The first three lines are from main's misc.py, the last three from this commit's." WITH "The first run used misc.py from main, the second from this commit."

### Reader

1. This adds an integration test for a race in the Linux kernel’s deferred grant cleanup. The race can trigger a warning that panics qubes configured to panic on the first warning.

2. The reclaim timer can free a grant before the kernel counts it, leaving the counter at -1 and triggering a warning. Qubes with `kernel.warn_limit=1`, including Whonix qubes, panic.

3. The test runs two qubes that share grants, limits the freeing qube to 5% of a CPU and checks its kernel log for the warning after three minutes. The kernel fix is separate, in QubesOS/qubes-linux-kernel#1438.

4. The CPU cap gives Xen a chance to deschedule the freeing qube between adding a grant to the list and counting it, making the race more likely.

5. How reliably does the test fail on unfixed kernels? Can it pass if either helper fails or the freeing qube panics before the log is collected? Has it passed on a fixed 6.18 kernel as well as 7.3? I’d also check that the test infrastructure has the fixed kernels before merging.

6. “Both qubes run a new program from tests-data.”

   “Written with AI assistance: Claude Opus 5.5 wrote the test and this description and ran every test run, GPT 6.3 Astra and Gemini 4 Neon reviewed the test, GPT 6.3 Astra reviewed this description, and nothing was checked by hand.”

7. Yes. The test depends on scheduling, so I’d want to see how consistently it reproduces the warning across runs and whether the fixed kernels pass every time.
