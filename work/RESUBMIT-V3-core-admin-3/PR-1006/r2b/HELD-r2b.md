# QubesOS/qubes-core-admin#1006: held after patch round r2, round 2

Lane RESUBMIT-V3-core-admin-3, Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 16 Dec 2026, 10:02-10:45 UTC. Nothing was pushed, posted or queued. No dom0 package was swapped and no qube was created; the only change on perf2bm is the copied package `pkgs/core/qubes-core-dom0-4.4.1-1.rv7pr.fc41.noarch.rpm` and `run7.sh` in `/root/e2e/RV3CA3-1006/` (the lock was never taken).

## Done, as the orchestrator asked at 09:23Z

| Asked | Done |
|---|---|
| Read ben's review and quote it | ben-grande, 10 Dec 18:46Z ([comment](https://github.com/QubesOS/qubes-core-admin/pull/1006#issuecomment-7596718178)): "Please split the commit into separate ones. - one for the tests before your change - one for the changes you made, including relevant tests." Inline on `has_unknown_domains()`'s caller ([thread](https://github.com/QubesOS/qubes-core-admin/pull/1006#discussion_r4877407282)): "When does this happen?" He said nothing about an XSWatcher interval beyond that question. |
| `balanced_max` from the maximum the balance used | `do_balance()` copies `mem_max` in the loop that already copies `prev_mem_actual`, before the donor wait, and sets `balanced_max` from it after `mem_set()`. |
| Timed-wakeup assertion in the existing test | `TC_20.test_000` starts 4 s before the due time: the first wait must get `4.0`, then one balance without a notify. |
| `except Exception:` | With `# pylint: disable=broad-exception-caught`, as `mem_set()` writes it. |
| Comment for ben's thread | At `has_unknown_domains()`'s caller. |
| `mock.patch.dict` for `sys.modules` | The Xen modules are mocked only inside `unittest.mock.patch.dict()`. |
| Target-value asserts | `test_000` and `test_001` compare targets before and after. |
| Commit messages and layout | ben's two commits: ce53466b `tests: check when qmemman balances at once` (passes on main), 65f41777 `Do not rebalance surplus memory on every meminfo update` (the change with its tests). style-check commit-msg 0 failures, 0 warnings on both. |

Tree `c53cff10478168e675457a65edd6973b2a0c1967`; `git diff --shortstat fb2b66d8`: +295 -21 (round 1's tree cc4fcced: +285 -21; 131 non-test lines against 127). The ten extra lines are the `mem_max` copy (4) and the new `test_003_max_lowered_while_balancing`, less the test cuts.

CI (.gitlab-ci.yml commands, Fedora 41 container, same image as main's run): main fb2b66d8 14 failed 1072 passed; ce53466b 14 failed 1075 passed; 65f41777 14 failed 1079 passed; failing IDs the same 50 as main's (no loop devices); pylint, mypy, black exit 0. Main's code with the final tests: 5 failed in `qubes/tests/qmemman.py` (test_250 for the new `balance()` signature, test_003, test_010, test_011, TC_20.test_000). Mutations, each one line on the final tree: old `balanced_max = dom.mem_max` fails test_003; `wait(None)` fails TC_20.test_000; no due-time clear fails TC_20.test_000 in 0.30 s.

`test_003_max_lowered_while_balancing` went into the second commit: main's code fails it too in this fixture (traced: after the first balance Xen has about 56 MiB free, and main's sum of 64 MiB target change plus about 6 MiB stays under the 150 MiB threshold, so main keeps 3000 MiB).

## Why it is held

Patch round 2 (`COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-r2-patch/round-2`, GPT 6.3 Astra) blocks on two new points; the decision says to stop and hold on a new point:

1. The donor-timeout branch of `do_balance()` returns before `balanced_max` is recorded, so a maxmem raised and put back during the wait can leave a target above the maximum (critic's mocked run: 2985.23 MiB against a 2936 MiB maximum, kept after 5 s). Accepted from the code; my own scratch run didn't reach the timeout branch, so the numbers are the critic's.
2. No test checks that a watcher event wakes an idle worker: removing both `DEFERRED_BALANCE.notify()` calls keeps all tests green. Accepted.

Both fixes stay in the owners and are small (about 2 non-test lines, about 30 test lines): RESPONSES.md in the round folder has them. Not started, because of the hold: shape round, KSM-free run7 on perf2bm (staged, lock free, KSM run=0 at 10:3xZ; the throwaway qubes would be created again with setup.sh), FACTS.md, body, reply to ben, queue items.

Tracker note on main's `save_mem()` defect, written and not queued: `PR-1006/TRACKER-NOTE-save_mem.md` (main only; release4.3 doesn't have 7b50ef36).

## For the orchestrator

A decision only you can make: a third patch round with the two fixes (the decision of 09:23Z allows rounds 2 and shape only), or leave #1006 as it is on GitHub. The branch, both patches and a bundle are in this folder.

## Models

Every step in this pass (code, tests, CI, scratch runs, responses, this record, the tracker note): Claude Opus 5.5. Critic: GPT 6.3 Astra (round 2).
