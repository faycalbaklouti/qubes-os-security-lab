# QubesOS/qubes-core-admin-client#541: decision

Decision: rewrite. One new commit on current main replaces the posted one.

| | Posted | Revision |
|---|---|---|
| Commit | 873d64a6 on 9bd168a | c401443b on main e0746d6, tree 43b50ff477b42624c67394c419cbe8a7c59ad53a |
| `git diff --shortstat` against its base | 2 files changed, 64 insertions(+) | 2 files changed, 43 insertions(+) |
| Non-test lines (app.py) | 12 | 5 |
| Loops over `_vm_objects` in `refresh_cache()` | 2 (main: 1) | 1 |
| Tests | 3, 52 lines | 2, 38 lines, in TC_00_VMCollection |
| Commit message | `app:` prefix, tool `Co-authored-by` trailer | no prefix (as 79c7392), no trailer |

Why the posted code doesn't stay: the posted commit added a second loop over the VM objects after the reconcile loop of `VMCollection.refresh_cache()`, behind a second `cache_enabled` check, with a `typing.cast` and a five-line comment. That loop does the job the reconcile loop owns: deciding what each surviving object takes from the new `admin.vm.List` reply. `refresh_cache()` already drops `state` from the reply when caching is off, so the second check is dead weight. One of its three tests fed a reply without `state=`, which qubesd never sends, so it only tested a guard. The commit also carried a tool co-author trailer, which the 14 Dec rules forbid.

What the revision is: one `elif` at the end of the existing reconcile loop. An object whose name and class are unchanged and whose power-state cache is empty takes the state from the reply, as `get_blind()` already does for new objects (79c7392, marmarek). A cached state stays, because an event may have set a newer one. Two tests: test_013 fills the cache of existing objects from a second list reply without `admin.vm.CurrentState`, and test_014 keeps a state set by an event.

Owner: `VMCollection.refresh_cache()` (qubesadmin/app.py). Reused: the reconcile loop and `get_blind()`'s use of the reply's `state`. Not reused, on purpose: no new helper, no second cache flag check.

Rejected review points, with their evidence, are in the council record (round 3: the rename branch can't hold an object that needs a fill, because qubesd keeps `name` write-once; round 3: the pylint directive's placement follows the file).

Maintainer comments: none (marmarek's PipelineRetry of 15 Dec 03:05 UTC only), so no reply goes with the revision.

Who wrote what: the plan, the code, the tests and the commit message by Claude Opus 5.5 (the writer gate's choice; Fable 5.2 and 5.1 were unavailable). The posted commit 873d64a6 was also written by Claude Opus 5.5. Council critics: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (round-by-round in the council record).
