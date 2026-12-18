# Council PERF-QUBESD-START-MORE-sortkey-pr-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 49 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-sortkey-pr-body/round-1/cut-body.pre-council.md` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The sort key for vms() and admin.vm.List was requested on #855."
- REPLACE "On main, every loop over app.domains sorts all qubes, and each comparison goes through `__lt__`, which reads both qube names again." WITH "On main, every loop over app.domains sorts all qubes. Each comparison calls `__lt__` to read both names again."
- REPLACE "The rest come from loops over all qubes, such as the netvm loop check and the block extension at load." WITH "The rest come from loops over all qubes, such as the netvm loop check."
- REPLACE "This change sorts with a key computed once per qube. The order is now defined only in that key: dom0 first, then the other qubes by name." WITH "vms() computes one key per qube. That key alone defines the order: dom0 first, then the other qubes by name."
- REPLACE "admin.vm.List sorted twice, and it now keeps the order of the filtered collection because the policy filters only drop qubes." WITH "admin.vm.List skips the second sort because policy filters only drop qubes and preserve their order."
- REPLACE "Tests pin that order. They add qubes out of name order, filter out a qube between listed ones, and list a qube named before dom0." WITH "Tests cover out-of-order additions, filtering out a middle qube and listing a qube named before dom0."
- DELETE "There is one behaviour change."
- REPLACE "A RemoteVM named before dom0 compared as both smaller and larger than dom0, so its place in the list depended on the order the qubes were added in." WITH "A RemoteVM named before dom0 compared as both smaller and larger than dom0, so its position depended on insertion order."
- REPLACE "The table gives medians in ms, with min-max in brackets, from 50 runs per arm in every row. The one exception is plain release4.3 with 316 qubes, which has 49 runs." WITH "Times are medians in ms (min-max), from 50 runs per arm except plain release4.3 with 316 qubes (49 runs)."
- REPLACE "The rows with #1046 have #1046 (head f191e17f) in both arms, to show what remains once it is merged." WITH "Rows marked #1046 include f191e17f in both arms."
- REPLACE "In the lab, I installed each package and compared it with main. These outputs were identical to main's:" WITH "With each package installed in the lab, these outputs matched main's:"
- REPLACE "I didn't test a qubesd restart on bare metal. I also didn't test a system with remote qubes outside the unit tests, because the lab has none." WITH "I didn't test qubesd restarts on bare metal. The lab has no remote qubes, so only unit tests covered them."

### Reader

1. This reduces the time qubesd spends sorting qubes at startup. It also makes dom0 consistently appear first, even when a RemoteVM has a name that sorts before it.

2. Users with many qubes wait longer for qubesd to start because it repeatedly sorts the entire collection and reads both names on every comparison. Users with a RemoteVM whose name sorts before dom0 can also get different listing orders depending on when they added it.

3. `vms()` computes one sort key per qube, putting dom0 first and sorting the rest by name. `admin.vm.List` drops its second sort.

4. Computing the key once avoids repeated name lookups and gives every qube a consistent ordering. The second sort is redundant because policy filtering preserves the order of the remaining qubes.

5. I'd check that all VM classes follow the intended ordering, that every policy filter preserves it, and that no caller relies on a different order. I'd also check whether the 0.1 s saving after #1046 exceeds the variation between restarts.

6. I skimmed these sentences:

   > Tests cover out-of-order additions, filtering out a middle qube and listing a qube named before dom0.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.

7. Yes. I'd want to see how the restart timings were measured, especially with #1046 applied, and whether the tests cover the RemoteVM ordering case in both insertion orders.
