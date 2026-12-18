# Council PERF-QUBESD-STARTUP-pr-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 51 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/PERF-QUBESD-STARTUP-pr-body/round-1/cut-body.pre-council.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Loading qubes.xml gets slow with many qubes, because every lookup of a qube by name sorts all qubes first. A lookup by name and an `in` check iterate over the collection, and iterating sorts it with `__lt__`. Each call is cheap, but there are many of them." WITH "Loading qubes.xml gets slow with many qubes. Each name lookup and `in` check iterates over the collection, sorting all qubes first. Each `__lt__` call is cheap."
- REPLACE "Loading qubes.xml needs about ten such lookups per qube, for example to find dom0 as each qube's default guivm and audiovm." WITH "The loader makes about ten lookups per qube, including dom0 for the default guivm and audiovm."
- REPLACE "With this change, lookups by name and `in` checks scan the dict directly." WITH "Name lookups and `in` checks now scan the dict directly."
- REPLACE "Names are unique, because `add()` refuses a second qube with the same name. The answer of `in` doesn't depend on the order." WITH "`add()` rejects duplicate names, and `in` doesn't depend on order."
- REPLACE "Iterating over `app.domains` keeps its order, dom0 first and then by name." WITH "`app.domains` still iterates over dom0 first, then by name."
- REPLACE "Lookups by UUID or by qube object still go through the sorted collection. `add()` doesn't refuse a duplicate UUID, so a scan in another order could return a different qube." WITH "UUID and qube object lookups still use sorted order. `add()` allows duplicate UUIDs, so changing the order could return a different qube."
- REPLACE "On bare metal (Qubes OS 4.3.2), I loaded copies of qubes.xml with 16, 116 and 316 qubes in offline mode. That used release4.3 with and without this commit, which applies cleanly there." WITH "On bare metal (Qubes OS 4.3.2), I loaded qubes.xml copies offline using release4.3 with and without this commit, which applies cleanly there."
- REPLACE "With 316 qubes, one load in qubesd now sorts the qubes 1,239 times instead of 4,089. The remaining sorts come from loops over all qubes and from lookups by qube object." WITH "With 316 qubes, sorts per load in qubesd fell from 4,089 to 1,239. Loops over all qubes and qube object lookups account for the rest."
- REPLACE "qubes.xml as written on stop was also the same, apart from the order of tags, which changes between runs of main too." WITH "On stop, qubes.xml matched except for tag order, which varies on main too."
- REPLACE "Four integration tests in qubes.tests.integ.basic create qubes and refuse a taken name, and they pass on main and with this PR." WITH "Four qubes.tests.integ.basic tests for qube creation and duplicate name rejection pass on main and with this PR."
- REPLACE "The new unit test fails on main, passes with the fix and fails again with the fix reverted." WITH "The new unit test fails on main, passes with the fix and fails after reverting it."

### Reader

1. This speeds up loading `qubes.xml` on systems with many qubes. It avoids sorting the entire collection for lookups where the order can't affect the result.

2. Users with many qubes wait longer for `qubesd` to start. On a system with 316 qubes, loading the configuration sorted the collection 4,089 times. Every Admin API call also incurs the cost of looking up its source and destination by name.

3. Name lookups and membership checks scan the dictionary directly. Normal iteration still returns dom0 first, then qubes by name. UUID and qube object lookups keep their existing order.

4. Names are unique, and membership checks only need a yes or no. UUIDs can be duplicated, so changing the search order could change which qube a lookup returns.

5. I'd check whether renaming a qube also enforces name uniqueness, whether duplicate UUIDs still resolve to the same qube, and how much time the change saves on a real `qubesd` restart.

6. I'd have skipped these sentences:

   > Each `__lt__` call is cheap.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the tree's shape and cut this text, and nothing was checked by hand.

7. Yes. The comparison counts explain where the work goes, but I need the before-and-after timings to judge whether users will notice the improvement. I'd also look for regression tests covering lookup order.
