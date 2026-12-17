1. The release4.3 backport in qubes-core-admin#1005 introduced a disposable startup race that broke the `system_tests_dispvm` job. The author is testing a smaller fix and asks whether to submit it or revert the backport. The remaining openQA failures have separate explanations.

2. When the preload limit drops during startup, cleanup can delete a disposable whose volumes are still in use. That leaves a qube outside qubesd's control and breaks teardown for every subsequent test in the job. The text doesn't say whether users have encountered this outside testing.

3. The proposed fix makes `DispVM.cleanup()` acquire the startup lock, following `admin.vm.Remove`.

4. Backporting the missing cancellation commits directly caused `qvm-start` to hang when a qube was killed or shut down during startup. The smaller fix uses an existing locking pattern.

5. I'd check whether cleanup can already hold the startup lock when called, whether shutdown during startup still completes, and whether the full disposable test job passes. I'd also want to know what behavior reverting #1005 would bring back.

6. I would have skimmed these sentences:
   - "The rest failed the same way in earlier R4.3 builds: Dom0Upgrade on whonix-gateway (onion repo unreachable over Tor), dispvm_perf, the gpu and vnc clipboard_and_web modules, whonixcheck and the suspend softfails."
   - "Written with AI assistance (triage of the openQA logs and the tests by Claude Opus 5.5)."

7. There is no "Testing and verification" section to open. I'd open one on the proposed PR to check the race reproducer, the shutdown regression and the completed disposable test results.
