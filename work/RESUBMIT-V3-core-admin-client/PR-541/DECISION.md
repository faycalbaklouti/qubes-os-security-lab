# QubesOS/qubes-core-admin-client#541: decision

## 17 Dec 2026: rebase onto main after #445 (current)

Written by Claude Opus 5.5 (`PI_MODEL` claude-opus-5-5; the writer gate's model while Fable is unavailable), lane RESUBMIT-V3-core-admin-client, resumed 17 Dec 2026 03:08 UTC after the orchestrator's note that #541 conflicts with `main`.

### State read

- PR: open, head 3e3dbeb (our signed revision of 16 Dec, tree c92aa706, pushed 08:16 UTC by the judge), `mergeable: false`, `mergeable_state: dirty` (anonymous API, 17 Dec 03:1x UTC). Comments: marmarek's `PipelineRetry` (15 Dec 03:05 UTC, which only retriggers CI) and Codecov. No review, no inline comment, nothing since 16 Dec. We never replied, and no reply is owed: nobody asked for anything.
- Upstream `main` is 5045a7b: marmarek merged #445 (hippalectryon-0) on 17 Dec 02:27 UTC, commits 723b9f1 `refactor VMCollection`, aad17bf `add utests and remove unnecessary cache check`, 2036cc5 `Preserve VMCollection refresh_cache(force=False) and VM list order`. The #445 thread doesn't mention #541.

### What #445 changed where #541 works

- `VMCollection.refresh_cache()` is one loop over the `admin.vm.List` reply. It creates a `QubesVM` with the listed class and power state for a new name or a changed class, moves a renamed object, and leaves every other existing object as it is. `_vm_dict` is gone (only `_known_names`), and `get_blind()` creates bare objects.
- The caching-off rule moved: `refresh_cache()` no longer drops `state` from the reply when `cache_enabled` is off; `QubesVM.get_power_state()` now ignores the cached value then.
- `TC_00_VMCollection` gained test_013 to test_018 (membership, refresh, delitem, rename, invalidate, order). Our test_013 and test_014 clash with those numbers.

### What #445 didn't change

`QubesBase._invalidate_cache_all()` (the `connection-established` handler) still sets `_power_state_cache = None` on every existing object, and `refresh_cache()` still uses the listed state only for objects it creates. So after every connection or reconnection to qubesd, each existing object costs one `admin.vm.CurrentState` call on its next power state read. That is the problem #541 fixes, and `main` still has it: the reconnect test fails on 5045a7b (unit arms in r4/ci/logs).

### Decision: overlap, rebase

Not superseded, because `main` still lacks the fill. Not independent, because both change the same loop and the same test class (`git merge-tree` of 3e3dbeb with 5045a7b: conflicts in `qubesadmin/app.py` and `qubesadmin/tests/app.py`). The rebase keeps only what `main` lacks.

Owner note (C1.2):
1. Owner: `VMCollection.refresh_cache()`, which reconciles the cached objects with each `admin.vm.List` reply.
2. Existing parts reused: the loop already parses the reply's state into `power_state` and hands it to new objects; `_update_power_state_cache()` and `_invalidate_cache_all()` set `_power_state_cache` directly under `# pylint: disable=protected-access`, which is the idiom.
3. Siblings: new objects take the listed state in the same loop; events change it in `_update_power_state_cache()`.
4. Places this patch changes: one `elif` at the end of the loop's existing `if`/`elif`, the pragma line before the loop, and two tests at the end of `TC_00_VMCollection`.

The rebased fix is the 16 Dec design on the new loop: after the rename branch, `elif existing_vm._power_state_cache is None: existing_vm._power_state_cache = power_state`, with the same comment. A cached state stays, because an event may have set a newer one. A renamed object keeps main's handling, as on 16 Dec. No `cache_enabled` check is added: `main` now gives new objects the listed state whatever the setting and checks `cache_enabled` where the state is read, and the fill follows the same rule.

Tests: the two 16 Dec tests keep their bodies and move after test_018 as test_019_refresh_keeps_cached_power_state and test_020_refresh_fills_power_state_cache. Commit layout and messages stay: the test that passes on `main`, the fix, the test that needs the fix. The three messages are byte for byte those of 023aca0, 16c5b57 and 3e3dbeb; each still describes `main` and the change correctly (checked against 5045a7b).

Duplication (C3.7): loops over the cached objects in `refresh_cache()`: 1 on `main` 5045a7b, 1 on the branch. Places that set `_power_state_cache` from the list: 1 on `main` (the constructor call for new objects), 2 on the branch (the second is the new `elif`, for existing objects, which the constructor can't reach).

| | files | insertions | non-test lines | test lines | commits |
|---|---|---|---|---|---|
| 3e3dbeb against e0746d6 (posted 16 Dec) | 2 | 40 | 4 | 36 | 3 (test, fix, test) |
| rebased 711a7df..6ae22af against 5045a7b | 2 | 40 | 4 | 36 | 3 (test, fix, test) |

Code: every line of the three rebased commits was written in this session by Claude Opus 5.5, in the checkout with the edit tool (transcript /srv/lanes/RESUBMIT-V3-core-admin-client/out.jsonl on aws2). They repeat this lane's 16 Dec lines (attempt-1/out.jsonl, also Claude Opus 5.5) with the new loop's names and test numbers.

Body: three statements are no longer true on `main`: "With caching off, `refresh_cache()` already discards the listed state", "Draft #445 conflicts here because it also rewrites `refresh_cache()`", and the call counts if the new live run differs. They get edited in place (the orchestrator's resume note: "a one-line body update if the numbers changed"), and the edited body gets one cut-only prose round by another family. Title unchanged.

## 16 Dec 2026: rewrite

Written by Claude Opus 5.5 (the writer gate's model while Fable is unavailable), lane RESUBMIT-V3-core-admin-client, 16 Dec 2026.

### State read (GitHub snapshot 2026-12-16T03:03:15Z)

Open, one commit 873d64a on 9bd168a, title `app: fill empty power-state caches from admin.vm.List [perf:low]`. Comments: marmarek's `PipelineRetry` (2026-12-15T03:05:18Z, which only retriggers CI) and Codecov's report. There is no review and no inline comment, and nobody asked for a change, so no reply is owed. Upstream `main` is e0746d6, and `refresh_cache()` is unchanged there since 9bd168a.

### Decision: rewrite

The owner is `VMCollection.refresh_cache()`. Its reconcile loop already decides what each surviving VM object takes from a new `admin.vm.List` reply. The posted commit added a second loop over the same objects after it, behind a second `cache_enabled` check (`refresh_cache()` already drops `state` when caching is off), with a `typing.cast` and a five-line comment. One of its three tests fed a reply without `state=`, which qubesd always sends, so it only reached a guard. Its tests were in the fix commit, and it carried a tool `Co-authored-by` trailer.

The revision adds one `elif` at the end of the existing loop: an object whose name and class are unchanged and whose cache is empty takes the state from the reply, as `get_blind()` already does for new objects (Marek's 79c7392). A cached state stays, because an event may have set a newer one. The tests sit in `TC_00_VMCollection` and use the `expected_calls` fixture with a list of replies, so an extra `admin.vm.List` call fails too. The test that passes on the base comes first, then the fix, then the test that needs it.

An earlier rework (lane RESUBMIT-CODE-core-admin-client-w2a, revision c401443b) chose the same design. Its transcript isn't on this host, so its code counts as unverified, and every line here was written again in this session. This lane ran its own live test with stronger regression checks (council round 1).

### Size and shape

| | files | insertions | non-test lines | test lines | commits |
|---|---|---|---|---|---|
| posted 873d64a against 9bd168a | 2 | 64 | 12 | 52 | 1 (fix and tests together) |
| revision 84517bc..39e87cb against e0746d6 | 2 | 40 | 4 | 36 | 3 (test, fix, test) |

The diff shrinks. Loops over `_vm_objects` in `refresh_cache()`: 1 on main, 2 on the posted head, 1 here.

### Overlap

Draft #445 (hippalectryon-0, open, last updated 13 Dec 2026) rewrites `refresh_cache()`. `git merge-tree` of this branch with #445's head ebffe8c conflicts in `qubesadmin/app.py` and `qubesadmin/tests/app.py`; #445 alone conflicts with `main` only in `qubesadmin/tools/qvm_template.py`. #445 gives the reply's state only to objects it creates. marmarek asked its author on 16 Jul whether they are still working on it.

### Noticed, not changed

- `test_300_r4_no_space` errors on `main` and on every commit in the CI container (no `sudo mount` of a tmpfs there).
- One full-suite run of the fix commit, with two other CI containers running at the same time, also errored in `test_071_validators`, which asks the X server about colour names under Xvfb. Run alone it passes (logs/ci-541-c2-fix-solo.log).
- Release 4.3 makes the same calls, but its `VMCollection` and power events differ, so this change is for `main` only.
