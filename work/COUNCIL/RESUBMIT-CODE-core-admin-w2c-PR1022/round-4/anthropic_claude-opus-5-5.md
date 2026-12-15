1. The smallest fix is to add `"features-request"` to the internal-event tuple in `QubesMgmtEventsDispatcher.vm_handler`, so `admin.Events` never sends the field that the qube controls. The diff does only that: one changed line in `qubes/api/admin.py:80` and one test. Tree `6b71803c` is the same in `wt/new-1022` and in the PR head `c15d3ca2`. Only the commit message differs. The patch also applies cleanly to today's main `a9419362`.

2. `QubesMgmtEventsDispatcher.vm_handler` (`qubes/api/admin.py:70-85`) owns the decision about what `admin.Events` sends. The diff touches it in one place only, `qubes/api/admin.py:80`. Nothing else in the diff computes, filters or schedules events. `app_handler` (`:87`) never sees `features-request`, because the event is fired on the qube (`qubes/api/misc.py:77,121`). I found no second filter.

3. The existing helpers already do this:
   - The internal-event filter that Marek added in 354aa14c ("api/admin: don't send internal events in admin.Events") does the job, and the patch extends its tuple.
   - The test reuses the module's `self.vm` and the `unittest.mock.Mock(spec=[])` send_event fixture of `test_270`-`test_273` (`qubes/tests/api_admin.py:1620,1653,1705,1761`).

   Searches I ran:
   - `features-request|features_request` across the tree: the only fire points are `misc.py:77,121`, and the only handlers are in `qubes/ext/`.
   - `QubesMgmtEventsDispatcher|domain-is-fully-usable|vm_handler`: no existing test covers the internal-event filter.
   - `Mock(spec=[])` in `api_admin.py`.
   - Upstream main for a size or count limit: 84dc557e and 8f2b79ad (the FeaturesRequest entry limit) are not in main, and neither caps value size.

4. I would delete nothing. `test_278_events_skip_features_request` (`qubes/tests/api_admin.py:1876-1886`) tests behaviour, not a guard. It checks that `features-request` is dropped and that `test-event` is still sent, through the real `apply_filters` path. The `test-event` half is the positive control: without it the test would also pass if the dispatcher sent nothing. It fails with the fix reverted (`unit-arms.txt`: 1 failed, 298 passed) and passes on the branch (299 passed).

5. Behaviour beyond the bug:
   - Public behaviour: `admin.Events` listeners, `qvm-events` included, no longer receive `features-request`. The `domain-feature-set:*` events that follow a request are still sent. `doc/qubes-features.rst:71,120` and `qubes/vm/qubesvm.py:740` document the event as one for extensions.
   - Operators, defaults and existing tests are unchanged.
   - Round 3 points are all resolved in the message. O1/N2 is the singular "an event listener ... The listener then fails". O2 is "writes". O3 starts the second paragraph with "The features-request event". N1 is "this argument". The `Co-authored-by` trailer is gone. O4/G3, O6/G1/G2 and O5/G4 are kept with recorded reasons that touch neither tree nor message. O7 (signing) is the judge's step, with the tree checked as `6b71803c`.

BLOCKING: none

NON-BLOCKING:
- The commit `c1cf21dd` is unsigned. | The judge signs it with the faycalbaklouti identity, checks `git rev-parse HEAD^{tree}` = `6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265` and parent `d6f47cb4`, and only then force-pushes.
- The commit message doesn't say 4.3 is affected, which the repository guide (section 4) expects in the PR. | Say it once in the PR text, not the commit: the patch applied cleanly to release4.3 `d092db8b` in round 1. No release4.3 PR.

CHOICE: n/a
VERDICT: ship
