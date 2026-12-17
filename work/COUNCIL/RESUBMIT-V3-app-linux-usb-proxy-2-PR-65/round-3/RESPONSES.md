# RESPONSES, shape round 3 (critic GPT 6.3 Astra, VERDICT shrink), author Claude Opus 5.5

Reviewed tree: 39411d8b1f6ed41f867d9f24039db6f6bba2e8b4 (head 7a193d6). I applied only the removals the round asked for, and nothing else changed.

`git diff --shortstat origin/main` before (tree 39411d8b): 2 files changed, 225 insertions(+), 22 deletions(-). After (tree 642897d8): 2 files changed, 218 insertions(+), 22 deletions(-).

## BLOCKING

B1. Remove the assumption that an uncached port is unattached. **Accepted, removed.** The branch that held a port missing from the cache as `None` is gone: the `continue` checks, the `held = cache.get(port_id)` line and its comment. `on_qdb_change` again holds only ports that are in the cache, as in tree 642897d8. The critic is right that the removed branch made `utils.device_list_change` report a busy port as added and not attached. Its assignment loop could then queue an auto-attach, or an `ask-to-attach` prompt, for a device that is being attached. Without the branch, a port the cache doesn't know is processed as before this PR: added and attached from what QubesDB shows. In the race that round 2 raised, where an attach is requested in the milliseconds between a plug and the watch, that sends one extra `device-attach` but never offers the device again. I record it as the known limit in FACTS.md and on the proof page.

B2. Drop test_034's uncached seeding and its `device-added` assertion. **Accepted, removed.** test_034 again starts with port 1-1 cached, and its cache-timing and no-event checks stay.

## NON-BLOCKING

N1 to N5 confirm the rest of the design: the backend in the listed Port, the update after a successful call, reconciling after the call, ownership in `USBDeviceExtension`, the fixtures, tests 031 to 033 and 035 to 037, and the per-port refusal. Nothing to change.

## After the removals
- Commits: 0fff5af `q-dev: update the cache after attach or detach succeeds` (tree 86a6ae6f), ab3c29a `q-dev: list attachments from the cache again` (tree f23d6ed8), 1d44ef0 `q-dev: add tests for attachments listed from the cache` (tree 642897d892276198766e2c2bbf492238a79b32f6).
- TC_30: 15, 15 and 22 OK per commit. With this branch's tests, PR head 227e4ad fails both paused subtests, test_034 and test_035. Without the hold, 034 and 036 fail. Without the comparison after the call, 035 and 036 fail. Without the refusal, 037 errors (proof `unit/SUMMARY.txt`).
- mypy (CI command): no issues. black proposes the same lines on main and on the branch. style-check shape: 0 FAIL, WARN size 69 and test-ratio 118 of 120 at 3.9 (answered in SUMMARY.md). Commit messages: 0/0.
- The first live run on perf3bm built its `v4.head` package from e99e200, whose tree is this one (642897d8), and its `v4.nohold` package from the same tree minus the hold. So that run is the live proof of the shipping tree. The second run, for tree 39411d8b, was cancelled before it started.
- Per the lane brief, I hold the item with this tree for a fourth shape round, which the orchestrator grants with `GRANT-ROUND-4` in this item's council folder.
