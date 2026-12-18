1. Loading `qubes.xml` repeatedly sorts the entire qube collection just to look up individual qubes. This change avoids those sorts where the order can't affect the result.

2. Users with many qubes experience slow configuration loads. Every Admin API call also pays the sorting cost for source and destination lookups.

3. Name lookups and membership checks scan the dictionary directly. Iteration, UUID lookups and qube object lookups retain their existing order.

4. Names are unique, and membership checks only need a yes or no. UUIDs can be duplicated, so changing the lookup order could change which qube is returned.

5. I'd check that name uniqueness holds during loading and renaming, that duplicate UUIDs still resolve to the same qube, and how much wall-clock time the change saves on bare metal.

6. I would skim these sentences:
   - “The loader makes about ten lookups per qube, including dom0 for the default guivm and audiovm.”
   - “Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the tree's shape and cut this text, and nothing was checked by hand.”

7. Yes. The comparison counts explain where the work goes, but I want to see the actual before-and-after load times and whether the tests cover lookup semantics.
