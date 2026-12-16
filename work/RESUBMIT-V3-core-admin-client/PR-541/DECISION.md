# QubesOS/qubes-core-admin-client#541: decision

Written by Claude Opus 5.5 (the writer gate's model while Fable is unavailable), lane RESUBMIT-V3-core-admin-client, 16 Dec 2026.

## State read (GitHub snapshot 2026-12-16T03:03:15Z)

Open, one commit 873d64a on 9bd168a, title `app: fill empty power-state caches from admin.vm.List [perf:low]`. Comments: marmarek's `PipelineRetry` (2026-12-15T03:05:18Z, which only retriggers CI) and Codecov's report. There is no review and no inline comment, and nobody asked for a change, so no reply is owed. Upstream `main` is e0746d6, and `refresh_cache()` is unchanged there since 9bd168a.

## Decision: rewrite

The owner is `VMCollection.refresh_cache()`. Its reconcile loop already decides what each surviving VM object takes from a new `admin.vm.List` reply. The posted commit added a second loop over the same objects after it, behind a second `cache_enabled` check (`refresh_cache()` already drops `state` when caching is off), with a `typing.cast` and a five-line comment. One of its three tests fed a reply without `state=`, which qubesd always sends, so it only reached a guard. Its tests were in the fix commit, and it carried a tool `Co-authored-by` trailer.

The revision adds one `elif` at the end of the existing loop: an object whose name and class are unchanged and whose cache is empty takes the state from the reply, as `get_blind()` already does for new objects (Marek's 79c7392). A cached state stays, because an event may have set a newer one. The tests sit in `TC_00_VMCollection` and use the `expected_calls` fixture with a list of replies, so an extra `admin.vm.List` call fails too. The test that passes on the base comes first, then the fix, then the test that needs it.

An earlier rework (lane RESUBMIT-CODE-core-admin-client-w2a, revision c401443b) chose the same design. Its transcript isn't on this host, so its code counts as unverified, and every line here was written again in this session. This lane ran its own live test with stronger regression checks (council round 1).

## Size and shape

| | files | insertions | non-test lines | test lines | commits |
|---|---|---|---|---|---|
| posted 873d64a against 9bd168a | 2 | 64 | 12 | 52 | 1 (fix and tests together) |
| revision 84517bc..39e87cb against e0746d6 | 2 | 40 | 4 | 36 | 3 (test, fix, test) |

The diff shrinks. Loops over `_vm_objects` in `refresh_cache()`: 1 on main, 2 on the posted head, 1 here.

## Overlap

Draft #445 (hippalectryon-0, open, last updated 13 Dec 2026) rewrites `refresh_cache()`. `git merge-tree` of this branch with #445's head ebffe8c conflicts in `qubesadmin/app.py` and `qubesadmin/tests/app.py`; #445 alone conflicts with `main` only in `qubesadmin/tools/qvm_template.py`. #445 gives the reply's state only to objects it creates. marmarek asked its author on 16 Jul whether they are still working on it.

## Noticed, not changed

- `test_300_r4_no_space` errors on `main` and on every commit in the CI container (no `sudo mount` of a tmpfs there).
- One full-suite run of the fix commit, with two other CI containers running at the same time, also errored in `test_071_validators`, which asks the X server about colour names under Xvfb. Run alone it passes (logs/ci-541-c2-fix-solo.log).
- Release 4.3 makes the same calls, but its `VMCollection` and power events differ, so this change is for `main` only.
