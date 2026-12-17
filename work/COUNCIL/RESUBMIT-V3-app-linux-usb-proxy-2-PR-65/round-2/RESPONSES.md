# RESPONSES, patch round 2 (critic GPT 6.3 Astra), author Claude Opus 5.5

`git diff --shortstat origin/main` before this round (tree 642897d8): 2 files changed, 218 insertions(+), 22 deletions(-). After (tree 39411d8b): 2 files changed, 225 insertions(+), 22 deletions(-). The growth is the uncached-port branch (+6 non-test lines) and one assertion in test_034.

## BLOCKING

B1. The hold skips a port that isn't in the cache yet, so an attach that starts before the watch has seen a new device sends `device-attach` twice. **Accepted, fixed in the owner (`on_qdb_change`).** A port with a call in progress that QubesDB shows but the cache lacks is now held as not attached (`held = cache.get(port_id)`). The comparison still reports it as added, so discovery is kept, but not as attached. The caller's event is the only attach. The comparison after the call then reconciles, on success and on failure alike. A port in neither the cache nor QubesDB is skipped, so nothing is invented. test_034 now starts with port 1-1 missing from the cache and asserts `device-added:usb` and no frontend event. It fails on the previous revision, tree 642897d8 (arm `r5-c1old`), and passes now (22 OK). The variants without the hold, without the comparison after the call, or without the refusal each still fail their tests. Not reproduced on the built package: the window between the plug and the watch is milliseconds, and the lab can't time an attach into it. **Not done:** asserting "one frontend event through the caller" inside the unit test. The caller is core-admin's `DeviceCollection.attach`, or `attach_and_notify`, and both always send exactly one event after the handler returns. The fixture's `fire_event_async` is a plain `Mock` that can't be awaited, so the test asserts that the extension sends none. The live run G counts the events the frontend really gets.

## NON-BLOCKING

N1. Keep the extension's ownership of the cache, the two helpers, `else` and `finally`, and the comparison after the call. **Kept.**

N2. Keep the per-port refusal and test_037. **Kept.**

N3. Keep the three-commit order and the separate tests. **Kept.** There are no packaging, dependency or formatting changes.

N4. Cover the missing cache state with the existing helper and fixtures, not a new harness. **Done** through the initial cache of test_034 (zero extra harness lines). The live results are on the proof page. The runs are on perf3bm, and the PR body states only what those logs show.

N5 (efd0eec, S2/S6). **Accepted.** The message now says "A failed call, for example to a paused qube, left the wrong attachment in the cache. The next QubesDB change could then send a spurious attach or detach event."

N6 (efd0eec, S3/T7). **Accepted, adapted.** It now says "While a call runs, the QubesDB watch holds back attachment changes of that port, so only the caller reports a successful attach or detach." After B1, this also holds for a port the cache didn't know.

N7. Keep the subjects, the attribution, the bare issue reference and the subject-only test commit. **Kept.** style-check commit-msg gives 0/0 on all three. The PR body will come after the shape round, from FACTS.md.

Commits now: 4dbdc10, f9b5383, 7a193d6 (trees 22869952, 86dd4b3f, 39411d8b). TC_30 15/15/22 per commit. mypy is clean, black proposes the same lines on main and on the branch, and style-check shape has 0 FAIL with WARN size 74 and test-ratio 119/32.
