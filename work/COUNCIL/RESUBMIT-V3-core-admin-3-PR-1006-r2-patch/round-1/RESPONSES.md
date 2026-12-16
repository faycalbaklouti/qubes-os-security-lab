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

## What the revision for round 2 did (orchestrator decision 09:23Z: continue)

Tree c53cff10478168e675457a65edd6973b2a0c1967, commits ce53466b (tests that pass on main) and 65f41777 (the change with its tests), as ben-grande asked on #1006.

1. Blocking 1: fixed in the owner, `do_balance()`, no new branch. The loop that already copies `prev_mem_actual` before the donor wait also copies `mem_max`, and `balanced_max` is set from that copy after `mem_set()`. Only the maximum needs it: `refresh_mem_actual()` doesn't touch `mem_used`, and `refresh_meminfo()` needs `GLOBAL_LOCK`, which the balance holds. Balanced values are still recorded only for targets that were set, so a paused qube or an aborted balance stays unbalanced as before. New test `TC_10.test_003_max_lowered_while_balancing` (in the second commit; main's code fails it too in this fixture, because the 64 MiB correction plus about 6 MiB of free Xen memory stays under the 150 MiB threshold): the mocked `sleep()` frees the donor's memory and lowers qube 1's maxmem from 3000 to 2936 MiB, and the next report must set 2936 MiB. With the old line (`dom.balanced_max = dom.mem_max`) it fails (mutation run 1006v7-mut-snapshot).
2. Blocking 2: fixed in the existing `TC_20.test_000`. The first wait gets a due time 4 s ahead and must receive `4.0`, then the clock moves to the due time and the next pass balances once with no notify; then the failed Xen query and the unknown domain follow. Expected waits `[(4.0, 0), (None, 1), (None, 1), (None, 1)]`. A worker that waits with `None` fails (1006v7-mut-timed), and so does one that never clears the due time, within the bounded clock (1006v7-mut-noclear).
- `except Exception:  # pylint: disable=broad-exception-caught` in the worker, the form `mem_set()` in systemstate.py uses.
- Comment at `has_unknown_domains()`'s caller: "Xen lists a starting qube's domain before XSWatcher adds it (see force_refresh_domain_list), XSWatcher balances then".
- Xen modules are always mocked inside `unittest.mock.patch.dict(sys.modules, ...)`; the try/except import is gone, since every test replaces `xc` and `xs` anyway.
- `test_000` compares each target before and after; growth and the first report share one test, `test_001`, which checks that qube 1's target rises.
- `test_003`'s two later steps were cut: the lowered and repeated maxmem cases are now covered by the new test's second balance, one second after the first.
- Commit layout: ben-grande's two commits ("one for the tests before your change", "one for the changes you made, including relevant tests"); the orchestrator chose his request over C4.7's third commit.
- Commit wording as the critic proposed, plus "Each balance holds GLOBAL_LOCK throughout" (style-check W7).

Shortstat: cc4fcced +285 -21; c53cff10 +295 -21 (131 non-test lines, +4 for the snapshot; the new test adds 15 test lines, the cuts above remove 9). The growth is a (b) entry of C3.8: the critic reproduced the failure, and the test is what goes red when the snapshot is wrong.
