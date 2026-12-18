1. This speeds up qubesd startup by making the remaining sorts cheaper after #1046 removes most of them. It also makes dom0 reliably come first, including when a RemoteVM has a name that sorts before it.

2. Users with many qubes wait longer for qubesd to start because sorting repeatedly reads the same names. Users with a RemoteVM whose name sorts before dom0 can also get different listing orders depending on insertion order.

3. `vms()` computes one sort key per qube, putting dom0 first and sorting the rest by name. `admin.vm.List` drops its redundant sort. Tests cover insertion order, filtering and names that sort before dom0.

4. Computing the key once avoids repeated name lookups during comparisons. Filtering preserves the existing order, so there's no reason to sort the result again.

5. I'd check whether any VM subclass has intentional ordering rules that the new key bypasses, and whether the RemoteVM ordering case has a regression test. I'd also check whether the 0.1 s saving after #1046 is distinguishable from run-to-run variation.

6. I skimmed these sentences:
   - “As requested on #855, tests pin this order for out-of-order insertion, filtering out a middle qube and listing a qube named before dom0.”
   - “Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7837492022.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.”

7. Yes. The incremental saving after #1046 is small enough that I'd want to see the hardware, number of runs, timing spread and how the two changes were measured separately.
