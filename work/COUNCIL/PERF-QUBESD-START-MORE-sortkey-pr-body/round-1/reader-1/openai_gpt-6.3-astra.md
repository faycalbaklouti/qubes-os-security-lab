1. This reduces the time qubesd spends sorting qubes at startup. It also makes dom0 consistently appear first, even when a RemoteVM has a name that sorts before it.

2. Users with many qubes wait longer for qubesd to start because it repeatedly sorts the entire collection and reads both names on every comparison. Users with a RemoteVM whose name sorts before dom0 can also get different listing orders depending on when they added it.

3. `vms()` computes one sort key per qube, putting dom0 first and sorting the rest by name. `admin.vm.List` drops its second sort.

4. Computing the key once avoids repeated name lookups and gives every qube a consistent ordering. The second sort is redundant because policy filtering preserves the order of the remaining qubes.

5. I'd check that all VM classes follow the intended ordering, that every policy filter preserves it, and that no caller relies on a different order. I'd also check whether the 0.1 s saving after #1046 exceeds the variation between restarts.

6. I skimmed these sentences:

   > Tests cover out-of-order additions, filtering out a middle qube and listing a qube named before dom0.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.

7. Yes. I'd want to see how the restart timings were measured, especially with #1046 applied, and whether the tests cover the RemoteVM ordering case in both insertion orders.
