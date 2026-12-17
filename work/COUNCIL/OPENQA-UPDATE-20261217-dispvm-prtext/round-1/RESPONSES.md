# Round 1 responses (prose), author anthropic/claude-opus-5-5

Taken: both cut texts, with two restorations of fact in the body.

- Title cut ("ongoing startup"): taken.
- Body cuts 1 to 8: taken as written. Cut 5 drops the title of the commit on main ("Cancel startup on request for domain
  to stop"); ben wrote it and the proof page names it, so the body doesn't need it.
- Cut 9 ("because cleanup reads `default_netvm.name`"): **restored "its".** Without it the sentence reads as if
  `DispVM.cleanup()` read `default_netvm.name`; it is the harness cleanup.
- Cut 10 ("`qvm-start` timed out after 150 s if killed or shut down during startup"): **restored the fact.** `qvm-start`
  has no 150 s timeout of its own; the test stopped it after 150 s without an answer, and it was the qube that was
  killed or shut down. The sentence now reads "`qvm-start` got no answer within 150 s when its qube was killed or shut
  down during startup".
- Title reader, points 2 and 5 (no symptom in the title, what happens on a failed or cancelled start): the body's
  first paragraph gives the symptom. A failed start releases the lock and `cleanup()` then deletes the qube, as
  before; the unit test and the "start that fails" scenarios cover it.
- Body reader, point 5 (can a failed start call `cleanup()` while holding the lock; can it block forever): every
  production caller of `cleanup()` runs it in its own task (`asyncio.ensure_future`), except the disposable template's
  `domain-remove-from-disk` handler, which holds no disposable's startup lock. `DispVM.start()`'s failure path calls
  `kill()` and `_delete_domain()` after `QubesVM.start()` has released the lock. `cleanup()` waits as long as the start
  takes; a start that can't finish fails at its own qrexec timeout.
- Body reader, point 7 (was the hang checked against this patch): yes, the fourth paragraph of the Testing fold says
  kill and shutdown during a start behave as on 4.3.55 with this branch.

Round 2 runs on the final text, which also carries the TC_20 results of a run with the dom0 display.
