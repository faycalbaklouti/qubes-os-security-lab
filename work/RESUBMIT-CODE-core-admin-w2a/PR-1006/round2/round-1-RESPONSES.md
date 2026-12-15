# Responses, round 1 (plan), QubesOS/qubes-core-admin#1006

Author: anthropic/claude-fable-5-2. Valid critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon,
ai-gateway/gemini/gemini-4-carbon. anthropic/claude-opus-5-5 returned one routing sentence and no review; it is
recorded as not done (council SUMMARY.md: "failed or refused"). All three valid critics chose option B with
changes. The revised plan is PR-1006/PLAN.md in the lane dir.

Scope note used below: this lane writes the patch and its commit messages. The PR description, title and reply
are written by the prose step from FACTS.md after the shape round and get their own council round. Points about
those texts are passed on in FACTS.md and are not blockers of the patch.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1: B suppresses balances under memory pressure (donor-only request, 512/1024 MiB example) | Accepted, fixed in the owner. The limit now applies only to requests that move surplus: a request that takes a qube down to its preferred memory (what `balance_when_low_on_mem()` does to donors) falls through to the existing test. The condition is read in the loop that already computes `pref`, so the allocator's work is not repeated. A unit test covers a donor cut inside the interval. |
| B2: "No qube is short of memory meanwhile" is false (390 to 400 MiB example, change under 15 MiB) | Accepted. The sentence is gone. Any request that gives memory to a qube at or below its preferred memory now bypasses the limit, whatever its size, so the example is applied as on main. First reports, growth and a raised `maxmem` are covered by the same rule when the qube needs the memory; when it does not, its share of the surplus waits for the next event after the interval, which the plan states. |
| B3: "up to 5 s older" promises a deadline B cannot meet; shutdown inside the interval | Accepted. `del_domain()` clears the time, so a domain removal is balanced at once. `do_balance()` writes `qmemman-avail-mem` also when it applies no balance. The plan states that redistribution of surplus has no deadline without a later event, and why nothing is short meanwhile. A test covers a skipped balance followed by nothing: the file holds the new value. |
| B4: one combined test does not establish the preserved behaviour | Accepted. Two commits: baseline tests that pass on main (spare memory handed out, qube below preferred memory, donors cut), then the change with tests that fail without it. Mocked monotonic clock, target writes observed through the mocked `xc`. |
| B5: performance evidence does not establish B's trade-off | Accepted. The plan uses no number from the 10 Dec run for B. The replay is repeated for the final code at 1, 2, 3, 5 and 10 s with balances, target writes, balances stopped by a slow donor and time below preferred memory, and the live run compares installed packages on bare metal with KSM off, stock, patched, stock. |
| NB1: one named interval, one timestamp, advance on an applied balance only, define partial failure | Accepted. The time is recorded right after the test passes; a balance that stops early on a slow donor counts. A skipped or empty request does not touch it. |
| NB2: keep only machinery justified by a demonstrated regression; reuse `construct_dominfo()` | Accepted. |
| NB3-NB5: overstated sentences ("on every update", "users report the same", "reviewers asked for less") | Accepted. Problem and maintainer sections rewritten with the log's numbers and what ben-grande asked. |
| NB6: revised PR text unspecified | Passed to the prose step (scope note). The plan lists what the reply must say. |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1: low-memory donor reclamation blocked | Accepted, same fix as GPT B1. |
| B2: timestamp placement on a stuck donor and clock source unspecified | Accepted. `time.monotonic()`, recorded right after the significance test, before the loop. A dedicated test of the `ntries <= 0` path is rejected: the change does not touch that path, and the time is set before it is reached, which the interval test already depends on (finding class (d) of rule CG4: a guard test, not a behaviour). |
| B3: false staleness bound; shutdown and new-qube cases | Accepted for the shutdown (cleared in `del_domain()`) and for the file (written on skipped balances; readers checked: `qubes/vm/mix/dvmtemplate.py:570` and `qubes/app.py:612`). First report of a new qube: it is served at once when it is at or below its preferred memory or has an unknown target of 0; otherwise only its share of the surplus waits. Stated in the plan. |
| B4: no live plan for B; misattributed bare-metal number | Accepted. See "Verification of the B tree"; the must-keep-working list is in it. |
| B5: contradictory test and commit-split plan | Accepted. See "Commits". |
| B6: no plan for history, messages, title, body, reply | Accepted for history and commit messages ("Commits"). Title, body and reply go to the prose step (scope note). |
| NB1: #9227 overclaimed, ben's sentence misused | Accepted, rewritten. qubes-issues#1587 and #10857 are no longer cited. |
| NB2: B plus C interaction at `maxmem` | Accepted, stated in Trade-offs: one rewrite of unchanged targets per interval is left; the formula is C's subject. |
| NB3: 5 s unjustified | Accepted. The interval is chosen from the replay table at 1, 2, 3, 5 and 10 s. |
| NB4-NB5: plan prose, internal identifiers | Accepted for the plan; nothing from it goes into public text unchanged. |

## ai-gateway/gemini/gemini-4-carbon

| Point | Answer |
|---|---|
| B1: donor squeeze and domains with `last_target == 0` | Accepted, same fix. A target of 0 is "at or below its preferred memory", so such a request is not limited. |
| B2: unbounded staleness after a shutdown breaks the refill of preloaded disposables | Accepted. `del_domain()` clears the time when a domain is removed (after the early return for a reserved one). The file is also written on skipped balances. |
| B3: relies on option A's bare-metal run | Accepted. New run on B's tree, KSM off, with the regression list (start through `do_balloon`, growth under pressure, shutdown and `qmemman-avail-mem`, reboot reservation). |
| B4: no text decisions | Commit subjects and bodies are in "Commits". The rest goes to the prose step (scope note). |
| NB1: timestamp before the donor-wait loop | Accepted. |
| NB2: constant next to `MIN_MEM_CHANGE_WHEN_UNDER_PREF`, `.format()` | Accepted. The attribute is a plain float with 0.0 for "no balance yet", as `DomainState.reserved` in the same package, instead of `Optional[float]`. |
| NB3: test class naming, non-zero `last_target`, mocked clock, two commits by force-push | Accepted. |
| NB4: trade-off with C at `maxmem` | Accepted, in Trade-offs. |
| NB5: plan prose | Accepted for the plan. |
