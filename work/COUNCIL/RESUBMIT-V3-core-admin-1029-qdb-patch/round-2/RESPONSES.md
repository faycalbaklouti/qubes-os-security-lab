# Responses to patch round 2 (critic GPT 6.3 Astra), author Claude Opus 5.5

Tree reviewed: eef8d9d6 (head c1b5feb2). New tree after this round: e2c47c71 (branch netvm-detach-v4, head c3c08820). `git diff --shortstat fb2b66d8`: before, 3 files changed, 144 insertions(+), 33 deletions(-); after, 4 files changed, 153 insertions(+), 33 deletions(-). The growth is the one-condition fix and its test below, a defect reproduced on the built package (run R in run H).

BLOCKING, a failed direct disconnect to none succeeds on retry without a detach: fixed in the owner, the second commit.
- `on_property_set_netvm()` now also detaches when the new value is None: `elif self.is_running() and (deferred_from is not None or oldvalue_running or newvalue is None)`. `detach_network()` already looks the interface up in the libvirt XML and returns when there is none, so a change to none removes any interface left by an earlier failure, and a repeated failure reaches the caller again. The only retry the old condition skipped is a repeated change to none: after a failed change to another net qube, the stored value is that net qube, which is running, so the repeat already detached.
- I kept the condition instead of detaching on every set, because main's test_145 asserts that connecting from none calls no `detach_network()`; this way no existing test changes. The second commit's message gains one paragraph: the property setter stores the new netvm before property-set:netvm runs, so a repeated change to no net qube sees no old net qube, and a change to no net qube always detaches.
- Test, in the tests commit: test_145 (TC_00_NetVMMixin, the existing fixture) gains the subtest "repeating a change to none after a failure": the first detach raises `libvirtError`, the assignment raises, the second assignment of None detaches again (`call_count == 2`). Arms (qdb-loop/out-ut4/): the posted head plus only the test delta fails it (`AssertionError: 1 != 2`), v4 passes, v4 without the new condition fails it (net.py then equals the posted one byte for byte), main plus the tests commit passes it (main detaches in pre-set, so it retries). test_145's other four subtests pass in every arm. Scratch arm 6 on v4: "attempt 2: ok, netvm=None, detach calls so far=2".
- Live: run J on the built v4 package (4.3.53-1.r1044r, from live branch 3559a2d4; logs/live/run-j.log): `qvm-prefs qube-2 netvm ''` while libvirt's detach fails exits 1 with netvm now none; repeating it exits 1 again with the same libvirtError, so the detach is retried as on stock (the posted package exited 0 there with nothing logged). Run J also repeated G, the regression cases, H and H2 on v4, with run H's results.

NON-BLOCKING:
- Commit 1's catch, import and warning: kept.
- Run H2's consequence: kept explicit; the held item's notes and FOLD-IN.md carry it for ben's decision.
- The missing-connection `AttributeError`: kept separate (TRACKER-NOTES.md note 2).
- Commit 2's validation, paused and deferred handling, `detach_network()`'s own XML lookup, the single `oldvalue_running` lookup: kept; the retry fix reuses `detach_network()` and adds no interface lookup of its own.
- Commit 3's fixtures and assertions: kept; the new subtest goes into the existing test_145.
- Commit 1, T7: accepted, "The pre-set handler detaches each running, unpaused qube that uses the default."
- Commit 1, W7/T3: accepted, "Later qubes remain disconnected even though their netvm shows the new default."
- Commit organization: kept.

All three messages: style-check `--kind commit-msg`, 0 failures, 0 warnings.
