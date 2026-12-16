# Responses, patch round r2 (round 1), QubesOS/qubes-core-admin#1006

Author: Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3, 16 Dec 2026. Tree cc4fcced (commits 6f2210d7, df4598b0, 209fa47d). Critic: GPT 6.3 Astra.

The orchestrator's decision of 07:44Z says to stop and hold if this round blocks, so neither fix below is in the code. Each blocking point gets the change it would need, in the code that owns the state.

## Blocking

1. `balanced_max` records a maximum that the target never used. **Accepted.** Checked in the code: `refresh_mem_actual()` sets `dom.mem_max` from `hotplug-max` or `static-max` (systemstate.py:222-228). The donor-wait loop of `do_balance()` calls it (systemstate.py:661) before `dom.balanced_max = dom.mem_max` (line 686). A maximum lowered during that wait is therefore recorded as balanced, even though the target came from the old one. The next balance doesn't treat the change as new, and the 64 MiB correction falls under `MIN_TOTAL_MEMORY_TRANSFER`. Fix in the owner, no new branch: take the snapshots from the state the targets were computed from, before the loop. Record `balanced_max` (and `balanced_used`) for each domain in `memset_reqs` right after `is_balance_req_significant()` returns True, next to the existing `prev_mem_actual` copy, instead of after `mem_set()`. Then a change during the wait differs from the snapshot, and the next meminfo update balances at once. A test in `TC_10` would lower the maximum from the mocked `refresh_mem_actual()` during a donor wait. Expected size: about the same number of non-test lines, plus one test.
2. No test exercises a timed wakeup. **Accepted.** `TC_20.test_000` gives only expired deadlines, and `test_011` calls `do_balance()` itself at the due time. A loop that waited with `None` instead of the remaining time would pass both. Fix in the existing test, no new class: start with a due time in the future, assert that `wait()` gets the remaining time, advance the mocked clock, and check that exactly one balance follows without another notify. The bounded-clock guard added in this revision stays.

## Non-blocking

- Shared `mem_info()` result, list annotation, `test_250` call: kept, as the critic advises.
- Owners (per-domain snapshots in `DomainState`, deadline in `SystemState`, one significance loop, separate growth threshold): kept.
- Changed maximum under pressure: kept symmetric. The body says that a raised maximum under pressure costs one extra balance with the same targets (scratch run on the TC_10 fixture: the branch writes all six targets again, main's code writes none, qube 1's target is 2112310693 on both).
- `except Exception` for the worker: open. The orchestrator asked to follow the file's pattern or say why not. The worker guards the same `do_balance()` call that qmemmand.py's two bare handlers guard (lines 137 and 167 on main). The critic prefers the specific catch from guide section 2. Either choice is one line. I would switch to `except Exception:` in the revision that fixes point 1, because it keeps `SystemExit` and `KeyboardInterrupt` out and still logs Xen and balance errors.
- Comment on the interval before XSWatcher adds a domain (ben's review thread): accepted for the same revision, one comment line at `has_unknown_domains()`'s caller.
- `sys.modules` cleanup: accepted. Use `unittest.mock.patch.dict(sys.modules, XEN_MODULES)` around the imports instead of the manual delete; same size.
- `test_000` and `test_001` assert writes, not target values: accepted. Compare the targets before and after, within the existing tests.
- Commit order against ben's two-commit request: kept (C4.7, three commits that each pass). The body won't call it the split he asked for.
- Commit 2 and 3 wording: accepted as proposed. The messages get rewritten with the revision.
- Installed-package comparison for this tree: not run, because the round blocked first. The RPM of tree cc4fcced is built (`qubes-core-dom0-4.4.1-1.rv6pr`, sha256 feb028d2...), and run6.sh is ready (stock, main, branch, main, branch counts, growth and regression arms, core-only swaps under `/root/e2e/LOCK`). Both would be rebuilt for the fixed tree.

`git diff --shortstat fb2b66d8`: before this round's input (held tree 9a8323dc) +279 -21; this tree cc4fcced +285 -21 (the bounded-clock guard in the test only; 127 non-test lines on both).
