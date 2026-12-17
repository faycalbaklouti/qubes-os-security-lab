# Round 3 responses (prose, last round), author anthropic/claude-opus-5-5

Taken: the cut texts (title unchanged), with two restorations of fact in the body. This is the text to post.

- Cut 1 ("using `admin.vm.Remove`'s lock"): **restored which lock.** The lock is the startup lock of the qube, which
  `admin.vm.Remove` also takes; "`admin.vm.Remove`'s lock" reads as a lock that belongs to that call, and the lock is
  the whole fix. The sentence now reads "Instead, `cleanup()` waits for startup to finish under the qube's startup lock,
  which `admin.vm.Remove` also takes."
- Cuts 2 to 4: taken as written. Cut 4 keeps the two failures apart (no net qube; GUI tests with the same errors).
- Cut 5 ("timed out after 150 s"): **restored "got no answer within 150 s"** for the third time, for the reason given
  in rounds 1 and 2: `qvm-start` has no timeout of its own, the test stopped it, and "no answer" is the finding.
- Reader point 5 (cleanup called while holding the lock; volumes after failed and successful starts; named
  disposables): answered in rounds 1 and 2. The fold shows `lvs=0` after the patched runs; the failed-start and
  named-disposable scenarios pass with both packages (proof page).
- Reader point 7 (openQA tests with the fix; tests for failed starts and deadlocks): openQA wasn't run, and the
  "Not tested" line says so. Failed starts are covered by the unit tests of the class and the late-failure scenario;
  no deadlock showed in any run, and every production caller of `cleanup()` runs it in its own task except the
  template's `domain-remove-from-disk` handler, which holds no disposable's startup lock.
