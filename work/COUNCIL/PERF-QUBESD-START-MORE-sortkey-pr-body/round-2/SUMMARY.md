# Council PERF-QUBESD-START-MORE-sortkey-pr-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.holdfix.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 36 s |
| reader body.holdfix.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.holdfix.md

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-sortkey-pr-body/round-2/cut-body.holdfix.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Most of these sorts come from lookups by name, which #1046 removes." WITH "#1046 removes most of these sorts by avoiding them for name lookups."
- REPLACE "vms() computes one key per qube. That key alone defines the order: dom0 first, then the other qubes by name." WITH "vms() computes one key per qube: dom0 first, then the rest by name."
- REPLACE "admin.vm.List skips the second sort because policy filters only drop qubes and preserve their order." WITH "admin.vm.List skips the second sort because policy filters only drop qubes."
- REPLACE "As requested on #855, tests pin this order. They add qubes out of name order, filter out a qube between listed ones and list a qube named before dom0." WITH "As requested on #855, tests pin this order for out-of-order insertion, filtering out a middle qube and listing a qube named before dom0."
- REPLACE "It now comes after dom0, like every other qube." WITH "It now comes after dom0."
- REPLACE "One run printed no result while another test lane replaced packages on that machine." WITH "One run printed no result during a concurrent package replacement."
- REPLACE "In each of 5 rounds, every arm got 1 untimed and 10 timed restarts, and the order of the arms rotated." WITH "Each of 5 rounds gave every arm 1 untimed and 10 timed restarts in rotating arm order."
- REPLACE "The arms take turns and the order rotates." WITH "The arms run in rotating order."
- REPLACE "It fails on main, passes with the change, and fails again with the change reverted." WITH "It fails on main, passes with the change and fails again on revert."
- REPLACE "In the CI container, the whole unit suite fails the same 139 tests on main and on the branch." WITH "In the CI container, the full unit suite fails the same 139 tests on both branches."

### Reader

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

## title.txt

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-sortkey-pr-body/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance change to how Qubes sorts qubes. It replaces pairwise comparisons with a sort key.

2. Not stated.

3. It sorts qubes using a key instead of comparing qubes directly.

4. Not stated.

5. Does the key preserve the existing ordering, including ties? Which operations get faster, and by how much on a system with a typical number of qubes?

6. None. Only the title was visible.

7. Yes. I’d look for before-and-after timings and a test that confirms the ordering stays the same. The section wasn’t visible in the supplied text.
