1. The release4.3 backport in qubes-core-admin#1005 introduced a race between disposable startup and cleanup. The author is testing a smaller fix and asks whether to submit it or revert #1005. They also explain which other openQA failures have separate causes.

2. When the preload maximum drops, cleanup can delete a disposable that’s still starting. Its volumes remain in use, and qubesd loses track of it, breaking teardown for every subsequent test in the job. The text demonstrates the impact on openQA but doesn’t say whether users encounter it outside the tests.

3. The proposed fix makes `DispVM.cleanup()` acquire the startup lock, following `admin.vm.Remove`.

4. Backporting the original cancellation commits caused `qvm-start` to hang when someone killed or shut down a qube during startup. The smaller fix uses an existing locking pattern.

5. I’d check that the race test and subsequent tests pass, that killing or shutting down a starting qube still works, and that no cleanup caller already holds the startup lock. I’d also ask what reverting #1005 would bring back.

6. “The rest failed the same way in earlier R4.3 builds: Dom0Upgrade on whonix-gateway (onion repo unreachable over Tor), dispvm_perf, the gpu and vnc clipboard_and_web modules, whonixcheck and the suspend softfails.”

   “Written with AI assistance (triage of the openQA logs and the tests by Claude Opus 5.5).”

7. There’s no “Testing and verification” section here. I’d open one in the proposed PR to check the race test, subsequent teardown and startup cancellation results.
