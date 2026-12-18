# Council PERF-QUBESD-STARTUP-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.pre-council.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 35 s |
| reader reply.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.pre-council.md

Cut text: `/srv/lanes/council/PERF-QUBESD-STARTUP-reply/round-1/cut-reply.pre-council.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every lookup of a qube by name and every `in` check on `app.domains` sorts all qubes first, and loading qubes.xml needs about ten such lookups per qube." WITH "Name lookups and `in` checks on `app.domains` each sort all qubes. Loading qubes.xml needs about ten such lookups per qube."
- REPLACE "With 316 qubes, one load called `QubesVM.__lt__` 1,187,865 times. With the PR it calls it 390,285 times, mostly from loops over all qubes." WITH "With 316 qubes, the PR cuts `QubesVM.__lt__` calls per load from 1,187,865 to 390,285, mostly from loops over all qubes."
- REPLACE "The PR makes those two operations scan the dict instead of sorting." WITH "Both now scan the dict instead of sorting."
- REPLACE "I timed a qubesd restart until the Admin API answers, on nested R4.4, with medians of 40 runs per arm." WITH "I timed qubesd restarts until the Admin API answered (nested R4.4, medians of 40 runs per arm)."
- REPLACE "Looping over `app.domains` still sorts every time. That costs about 150 us per loop with 316 qubes, with or without the PR." WITH "Each loop over `app.domains` still sorts all qubes and takes about 150 us with 316 qubes, with or without the PR."
- REPLACE "But it would define the order a second time next to `__lt__`, and `sorted(domains)` in admin.vm.List and the tests still use `__lt__`. So I left it out of the PR." WITH "I left it out because it would duplicate the ordering in `__lt__`, which `sorted(domains)` in admin.vm.List and the tests still use."
- REPLACE "Here is how long a restart takes with the stock package (R4.4, medians):" WITH "Median restart times with the stock R4.4 package:"
- REPLACE "Qubes that were never started slow the restart down the most, because libvirt doesn't know them." WITH "Qubes that never started cause the biggest delay because libvirt doesn't know them."
- REPLACE "For a qube libvirt doesn't know, each check is a failed libvirt lookup, and one start with 116 qubes made 12,699 of them." WITH "Each check on an unknown qube fails a libvirt lookup. One start with 116 qubes made 12,699 such lookups."
- DELETE "The rest is smaller."
- REPLACE "Reading them once would probably save about 0.1 s, but I haven't measured that change." WITH "Reading them once could save about 0.1 s. I haven't measured that change."

### Reader

1. `QubesVM.__lt__` is cheap, but qubesd repeatedly sorts all qubes during startup just to look one up. The proposed change removes most of those sorts. The reply also identifies other startup costs and asks which ones warrant separate PRs.

2. People with many qubes wait longer for qubesd to become ready. The delay is especially pronounced when many qubes have never started, although that has a separate cause.

3. Name lookups and membership checks on `app.domains` scan the underlying dictionary directly. Iterating over all qubes still returns them in sorted order.

4. Neither lookup needs sorted results. Changing the sort itself would duplicate the ordering rules in `__lt__`. The author leaves the block extension alone because #855 already changes that code.

5. I'd check that both lookup paths preserve their existing behavior for every supported key type and that iteration order stays unchanged. I'd also want the actual PR and proof links. Does the 390,285 figure count all remaining comparisons, most of which come from iteration? That sentence is ambiguous.

6. I would have skimmed these sentences once I understood the proposed fix:

   > One start with 116 qubes made 12,699 such lookups.

   > Under the profiler that handler took 4.0 of the 5.1 s load.

   > Python imports take about 0.25 s, and the old qubesd spends 0.09-0.16 s saving qubes.xml when it stops.

   > Written with AI assistance (Claude Opus 5.5 did the analysis and the benchmarks and drafted this reply, GPT 6.3 Astra reviewed the PR's plan and shape and cut this reply).

7. There's no “Testing and verification” section in this reply. I'd open the linked proof before merging to check the spread of the restart times, particularly for the smaller improvement with 116 qubes, and whether lookup behavior was tested.
