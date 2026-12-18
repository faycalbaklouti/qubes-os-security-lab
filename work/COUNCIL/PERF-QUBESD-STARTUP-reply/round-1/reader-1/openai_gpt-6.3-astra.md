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
