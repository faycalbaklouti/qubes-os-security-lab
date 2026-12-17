# Council OPENQA-UPDATE-20261217-matrix-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-reply-ben-2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader matrix-reply-ben-2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-reply-ben-2.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-matrix-reply/round-1/cut-matrix-reply-ben-2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "One more failure comes from our code: `system_tests_dispvm`." WITH "Our code also broke `system_tests_dispvm`."
- REPLACE "a preloaded disposable that is still starting" WITH "a preloaded disposable during startup"
- REPLACE "the qube that qubesd no longer tracks fails the teardown of every later test in the job" WITH "the qube qubesd no longer tracks breaks teardown for every later test in the job"
- REPLACE "during the start" WITH "during startup"
- REPLACE ", and I'm running the dispvm tests on it now." WITH ". I'm running the dispvm tests on it."
- REPLACE "Do you want it as a release4.3 PR, or would you rather revert qubes-core-admin#1005 there?" WITH "For release4.3, would you prefer a PR or a revert of qubes-core-admin#1005?"
- REPLACE "The backup restore failures are as said earlier:" WITH "Backup restores fail because"
- REPLACE "onion repo not reachable over Tor" WITH "onion repo unreachable over Tor"

### Reader

1. The release4.3 backport in qubes-core-admin#1005 introduced a race between disposable startup and cleanup. The author is testing a smaller fix and asks whether to submit it or revert #1005. They also explain which other openQA failures have separate causes.

2. When the preload maximum drops, cleanup can delete a disposable that’s still starting. Its volumes remain in use, and qubesd loses track of it, breaking teardown for every subsequent test in the job. The text demonstrates the impact on openQA but doesn’t say whether users encounter it outside the tests.

3. The proposed fix makes `DispVM.cleanup()` acquire the startup lock, following `admin.vm.Remove`.

4. Backporting the original cancellation commits caused `qvm-start` to hang when someone killed or shut down a qube during startup. The smaller fix uses an existing locking pattern.

5. I’d check that the race test and subsequent tests pass, that killing or shutting down a starting qube still works, and that no cleanup caller already holds the startup lock. I’d also ask what reverting #1005 would bring back.

6. “The rest failed the same way in earlier R4.3 builds: Dom0Upgrade on whonix-gateway (onion repo unreachable over Tor), dispvm_perf, the gpu and vnc clipboard_and_web modules, whonixcheck and the suspend softfails.”

   “Written with AI assistance (triage of the openQA logs and the tests by Claude Opus 5.5).”

7. There’s no “Testing and verification” section here. I’d open one in the proposed PR to check the race test, subsequent teardown and startup cancellation results.
