# Council OPENQA-UPDATE-20261217-matrix-reply-3, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-reply-ben-3.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 46 s |
| reader matrix-reply-ben-3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-reply-ben-3.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-matrix-reply-3/round-1/cut-matrix-reply-ben-3.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On 4.3.55, `cleanup()` deletes a preloaded disposable that is still starting, and the start then finishes on a qube that qubesd no longer tracks." WITH "On 4.3.55, `cleanup()` deletes a preloaded disposable mid-startup. It finishes starting untracked by qubesd."
- REPLACE "It sets `preload-dispvm-max` to 1, and a second later to an empty value, while the new preload `disp3745` is still starting and has no domain yet." WITH "It sets `preload-dispvm-max` to 1, then to `''` a second later while `disp3745` is starting but has no domain yet."
- REPLACE "But the start goes on and creates the domain, so the volumes are in use and the qube keeps running:" WITH "But startup creates the domain, keeping the volumes in use and the qube running:"
- DELETE "Every later test fails because of that qube."
- REPLACE "The teardown of test_016 timed out waiting for libvirt events" WITH "The test_016 teardown timed out waiting for libvirt events"
- REPLACE "After that timeout libvirtaio's drain stays marked as running, so each later teardown in the same test process fails at once on `assert self._finished is None`. That's all 29 later tests, 61 failures in 40 tests." WITH "The timeout leaves libvirtaio's drain marked as running. All 29 later teardowns in that process fail immediately on `assert self._finished is None`. The run had 61 failures in 40 tests."
- REPLACE "A kill cancels the task the start runs in, and for `qvm-start` that task is the Admin API handler of the call." WITH "A kill cancels the startup task, which for `qvm-start` is the Admin API handler."
- REPLACE "So `qvm-start` got no answer within 150 s when the qube was killed or shut down during its start." WITH "Killing or shutting down the qube during startup left `qvm-start` waiting for 150 s."
- REPLACE "With the commit, the connection is closed and the client gets an error instead, as on main." WITH "With the commit, the connection closes and the client gets an error, as on main."
- REPLACE "A second hang came when the domain of a starting disposable was destroyed from outside." WITH "Destroying a disposable's domain externally during startup caused a second hang."
- REPLACE "In my runs with the cancellation commits, a start cancelled by `qvm-kill` also left behind the volumes it had created." WITH "In my tests with the cancellation commits, `qvm-kill` also left volumes created during the cancelled start."
- REPLACE "When I killed a qube while its start was also starting its net qube, the net qube stayed paused." WITH "Killing a qube while it was starting its net qube left the net qube paused."
- REPLACE "So for the fix I'd keep #1005 and add one commit to release4.3, with its test in a second one." WITH "I'd keep #1005 and add separate fix and test commits to release4.3."
- REPLACE "In it, `cleanup()` takes the qube's startup lock, as `admin.vm.Remove` does, and so waits until the start is done." WITH "Like `admin.vm.Remove`, `cleanup()` takes the startup lock and waits for startup to finish."
- REPLACE "On a 4.3 test machine it removes the qube once its start is done, where 4.3.55 left it running untracked, and the dispvm tests show no new failures." WITH "On a 4.3 test machine the fix removed the qube after startup. 4.3.55 left it running untracked. The dispvm tests showed no new failures."

### Reader

1. This explains why the disposable preload test failed on 4.3.55 and why 29 later tests also had teardown failures. It proposes fixing the race on release4.3 without backporting main’s startup cancellation changes.

2. When the preload limit drops while a disposable is starting, qubesd can remove it from its list before the domain exists. The disposable then starts and keeps running untracked, with its volumes still in use. This affects users of preloaded disposables on 4.3.55.

3. The proposed fix keeps #1005 and makes `cleanup()` take the startup lock, as `admin.vm.Remove` does. Cleanup waits for startup to finish before removing the disposable.

4. Backporting startup cancellation introduced hangs, leftover volumes and a paused net qube in the author's tests. Waiting for startup avoids changing cancellation behavior on the stable branch.

5. I'd check whether any caller already holds the startup lock when it calls `cleanup()`, particularly after a failed start. I'd also want a regression test that verifies the domain, qubesd entry and volumes are all gone, and clarification of which failures remained in the patched run.

6. I skimmed these sentences:
   - “The run had 61 failures in 40 tests.”
   - “Our backport qubes-core-admin#1005 took "Give insightful name to domain removal method" and "Skip cleanup of named disposables" from your qubes-core-admin#867.”
   - “It left out "Cancel startup on request for domain to stop", "Shield start cleanup from cancellation" and "Skip halted exception on kill if cancelled start".”
   - “Written with AI assistance (log analysis, tests and text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There’s no “Testing and verification” section in this reply. I'd open it in the forthcoming PR to check the before and after results, especially whether the original race and subsequent teardown failures disappeared.
