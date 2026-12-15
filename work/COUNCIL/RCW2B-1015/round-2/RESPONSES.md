# Responses, council RCW2B-1015 round 2 (patch, commit b297df34, tree 9b9eb96b)

Written by Claude Fable 5.2 on 2026-12-14. Result of the round: blocking, 3 valid critiques (OpenAI,
Anthropic, Google), 3 blocking points. The answer is commit 5b05328b (tree e5f5982c) on `main` 54618967: the
comparison only, without the `firewall-changed` handler, plus an integration test. `git diff --shortstat`
against `main`: +31 before the round, +32 after. Outside tests the change went from 12 lines to 3; the one
line more in total is the integration test (23 lines) against the handler and its unit test (22 lines).

Triage (code skill C3.8): fixed in the code that owns the state, with no new branch: the handler is gone, so
the fix is the comparison in `is_preload_outdated()` alone. New branch: none. Own tracker item: what
`refresh_outdated_preload()` does to disposables that are still starting or already requested (it is on
`main` and in 4.3.53). Rejected: nothing.

## openai/gpt-6.3-astra

- BLOCKING, the new handler can discard a disposable that a request already waits for; choose option C unless
  that is resolved and tested: **accepted, option C.** The stock package shows the weakness of the refresh
  path today (logs/live-01-stock-first-run.log). After a property change of the disposable template, a
  preloaded disposable that was still starting was discarded and qubesd logged "Start failed" and "Task
  exception was never retrieved" (case L2). A request that was waiting for such a disposable returned only
  after 333 s, from a normal disposable (case L4). A `firewall-changed` handler would have added one more way
  into that path, so it is gone, with its unit test.
  The installed-package run of the new commit (logs/live-02-with-commit.log) records what was asked for:
  - A waiting, ready disposable with old rules: the next request doesn't use it. qubesd logs "Discarding
    preloaded disposable as it has firewall: rules", the request runs in a new disposable with the new rules
    (0 of 3 pings answered after a `drop` rule was added), and the next preloaded disposable has the new
    rules.
  - The rules change while a preloaded disposable is still starting: nothing happens at that moment, no error
    in the journal. Once it is ready, the next request discards it and runs in a new disposable.
  - The rules change while a request waits for a starting disposable: the request completes in the disposable
    it had taken, after 38 s, as on the stock package (37 s). The next preloaded disposable has the new rules.
  - A property change still replaces the waiting disposable, and the list refills after each use.
- The comparison's place, no early return, the fixtures, the cherry-pick record, the expiry limit, the tags,
  the issue line: kept as the critic describes. `release43-cherry-pick.txt` is replaced: logs/unit-arms.txt
  now has the test on the `release4.3` cherry-pick with and without the fix (ok, then the same assertion
  failure as on `main`), and names the v4.3.53 cherry-pick.
- Subject: **accepted**, "Discard preloaded disposables with outdated firewall rules" (58 characters).
- Commit body: **rewritten** along the proposed lines: the hand-out with the old rules first, then "Treat a
  preloaded disposable as outdated when its firewall rules differ from those of its disposable template".

## anthropic/claude-opus-5-5

- BLOCKING, the live run has not happened and the shape of the commit depends on it: **done**, see above; it
  decided against the handler.
- BLOCKING, every earlier reason came with an integration test: **accepted.**
  `test_022_preload_discard_outdated_firewall` sits next to `test_021` and differs from it in the two lines
  that change the disposable template (`firewall.rules = []` and `firewall.save()`). It stays in the commit
  only if it runs in three arms. The tests of that class need a GUI session in their set-up, which the test
  system didn't have in the first try (`test_021` failed there in `setUp` too); the run with a session is
  the next step, and the shape round gets the tree that results.
- `release43-cherry-pick.txt` had no outcomes: **replaced**, see above.
- Commit body, three points: **accepted**, see above. The first paragraph now ends "so it can reach what the
  new rules block".
- The log reason in `refresh_outdated_preload()`: no longer touched by this commit at all.
- Early return and expiring rules: kept out, as the critic agrees.

## ai-gateway/gemini/gemini-4-neon

- Commit body sentences 2 and 3: **rewritten**, see above; "that template" and the stranded possessive are
  gone.
- `release43-cherry-pick.txt`: **replaced**, see above.
