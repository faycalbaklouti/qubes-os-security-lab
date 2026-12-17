# Round 1 responses (plan), author anthropic/claude-opus-5-5

## Blocking

1. Tests inside the cherry-picks. **Rejected, with the maintainer's own request as evidence.** On #1005 ben-grande
   wrote (9 Dec 12:42 UTC): "I'd prefer that my commit was included as is, and then a separate commit made on top of
   it with your changes. This way it becomes easier to see what you have modified." His four commits therefore go
   in as cherry-picks with their tests, as he wrote them, changed only where release4.3's context needs it (each
   such hunk named in one bracketed line under the cherry-pick line). Anything we change beyond that goes into our
   own commit on top, and a test of ours for it goes into a separate commit (the user's rule applies to our
   commits). Each intermediate commit is checked with the unit suite.
2. Shield details. **Accepted.** The plan now names every hunk: 0be71ade wraps the failure notification, the
   `storage.stop()` calls and the `kill()` in `start()`'s failure paths; eac5a540 moves the helper to
   `qubes.utils.async_shield` with a new implementation and makes `cancel_start()` also ignore `QubesVMError`. The
   end state has the final helper once (upstream order kept, per point 1). Checked: a late start failure, where
   `start()` itself calls `kill()`; `kill()` during a start; an external stop during a start. The deadlock check
   found a candidate cycle on paper: `_domain_stopped_coro()` holds `_domain_stopped_lock` and waits for the startup
   task, while that task (a cancelled auto-cleanup disposable) waits in `_delete_domain()` for
   `_domain_stopped_future` (our 4.3-only wait from #1005) or in `remove_from_disk()` for the same lock. An external
   destroy during a disposable start tests it. If it hangs, our commit on top breaks the cycle.
3. Net qube side effect. **Accepted.** Test on base and branch: a stopped throwaway net qube with two clients;
   start one (which starts the net qube), kill it during the start, then check the net qube (state, qrexec) and
   start the other client. main is compared by code: its `start()` awaits `self.netvm.start()` inline, as release4.3
   does. If the branch regresses, the trade-off goes to the maintainer in the PR text and in the hold question
   (point 5).
4. Verification gaps. **Accepted.** Run TC_21 whole (test_012_preload_low_mem_early_startup, test_016 and the
   tests after it) plus TC_10; kill and shutdown during a start; kill of an already halted qube; the base arm is
   signed 4.3.55, which is the branch with the production changes reverted; leftover volumes (`lvs`) and untracked
   domains (`xl list` against `qvm-ls`) after every scenario.
5. No cited request for a release4.3 PR. **Accepted.** The Matrix reply asks ben and marmarek which they want, the
   release4.3 PR or a revert of #1005. The PR item is queued with `held/<id>.md` until they answer, so it is ready
   at once if they want it.

## Non-blocking

- Owner: accepted. `QubesVM.start()` owns the startup task; `cancel_start()` is shared by `kill()`, `shutdown()`
  and the stopped handler. The 4.3 waiter and `cleanup(force=)` stay.
- Test volume: measured on the built branch with the shape checker. The tests are ben's own upstream tests carried
  by cherry-pick at his request; if `test-ratio` fails, that is the reason given.
- Restore version: accepted. perf2bm has the signed 4.3.53 from `current`; the run records it, restores it under
  the lock, checks `rpm -V`, restarts qubesd and logs to `/root/e2e/SWAP.log`.
- Prose suggestions for the PR text: accepted, applied when the text is written from the final diff.
- Title: accepted in substance; behaviour first, priority left to the judge.
- Fallback placement: accepted. The revert alternative goes in the hold question, not the PR body.

CHOICE: A (backport), structured per ben's request, gated on the deadlock and net qube checks.
