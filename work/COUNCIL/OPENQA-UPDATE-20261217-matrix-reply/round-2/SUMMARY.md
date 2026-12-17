# Council OPENQA-UPDATE-20261217-matrix-reply, round 2 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-reply-ben-2.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 30 s |
| reader matrix-reply-ben-2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-reply-ben-2.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-matrix-reply/round-2/cut-matrix-reply-ben-2.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "One failure does come from our code: `system_tests_dispvm`." WITH "Our code caused one failure: `system_tests_dispvm`."
- REPLACE "So when `test_016_preload_race_less` lowers the preload maximum" WITH "When `test_016_preload_race_less` lowers the preload limit"
- REPLACE "Cherry-picking the cancellation commits to release4.3 doesn't work as is." WITH "The cancellation commits don't work as is on release4.3."
- REPLACE "For release4.3, would you prefer a PR or a revert of qubes-core-admin#1005?" WITH "Would you prefer a PR or a revert of qubes-core-admin#1005?"
- REPLACE "Restoring a backup in a disposable fails because the new tag protection meets the older client in the Debian and Whonix templates." WITH "Backup restore in a disposable fails because the new tag protection conflicts with the older client in Debian and Whonix templates."

### Reader

1. The release4.3 backport in qubes-core-admin#1005 introduced a disposable startup race that broke the `system_tests_dispvm` job. The author is testing a smaller fix and asks whether to submit it or revert the backport. The remaining openQA failures have separate explanations.

2. When the preload limit drops during startup, cleanup can delete a disposable whose volumes are still in use. That leaves a qube outside qubesd's control and breaks teardown for every subsequent test in the job. The text doesn't say whether users have encountered this outside testing.

3. The proposed fix makes `DispVM.cleanup()` acquire the startup lock, following `admin.vm.Remove`.

4. Backporting the missing cancellation commits directly caused `qvm-start` to hang when a qube was killed or shut down during startup. The smaller fix uses an existing locking pattern.

5. I'd check whether cleanup can already hold the startup lock when called, whether shutdown during startup still completes, and whether the full disposable test job passes. I'd also want to know what behavior reverting #1005 would bring back.

6. I would have skimmed these sentences:
   - "The rest failed the same way in earlier R4.3 builds: Dom0Upgrade on whonix-gateway (onion repo unreachable over Tor), dispvm_perf, the gpu and vnc clipboard_and_web modules, whonixcheck and the suspend softfails."
   - "Written with AI assistance (triage of the openQA logs and the tests by Claude Opus 5.5)."

7. There is no "Testing and verification" section to open. I'd open one on the proposed PR to check the race reproducer, the shutdown regression and the completed disposable test results.
