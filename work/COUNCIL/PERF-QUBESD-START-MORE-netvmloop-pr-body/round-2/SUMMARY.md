# Council PERF-QUBESD-START-MORE-netvmloop-pr-body, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.holdfix.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 41 s |
| reader body.holdfix.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.holdfix.md

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-netvmloop-pr-body/round-2/cut-body.holdfix.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The netvm loop check at load takes time that grows with the square of the number of qubes." WITH "At load, the netvm loop check takes time proportional to the square of the qube count."
- REPLACE "For each qube with a netvm, qubesd looks for its netvm in `get_vms_connected_to()`. That call collects all downstream qubes and reads every qube's netvm at each step." WITH "For each qube with a netvm, qubesd searches all downstream qubes for that netvm, reading every qube's netvm at each step."
- REPLACE "The check now walks up the netvm chain from the netvm and looks for the qube there, keeping a set of visited qubes as the guivm loop checks do. The load check and the netvm and default_netvm setters all replace the same membership test with this walk." WITH "At load and in the netvm and default_netvm setters, the check now follows the netvm chain back towards the qube. It tracks visited qubes in a set, as the guivm loop checks do."
- REPLACE "Like the old search, the walk stops at a loop that excludes the qube." WITH "The walk still stops at a loop that excludes the qube."
- REPLACE "With 16 qubes, loading qubes.xml takes as long as before." WITH "With 16 qubes, qubes.xml loads no faster."
- REPLACE "For the restarts, I ran Qubes OS 4.4 nested in QEMU/KVM with 8 vCPUs and 16 GiB, and KSM off on the host and in dom0." WITH "Restart tests ran on Qubes OS 4.4 nested in QEMU/KVM (8 vCPUs, 16 GiB, KSM off on the host and in dom0)."
- REPLACE "Each of 5 rounds gave each arm 1 untimed and 10 timed restarts, rotating the arm order." WITH "Each arm had 1 untimed and 10 timed restarts per round, with the order rotating over 5 rounds."
- REPLACE "Each row has 50 runs per arm except plain release4.3 with 316 qubes (49). One run printed no result during a concurrent package replacement." WITH "Each arm had 50 runs per row except plain release4.3 with 316 qubes (49): one run printed no result during a package replacement."
- REPLACE "Loading a mutual sys-net and sys-firewall netvm loop offline produced the same message and repair on both arms." WITH "Both arms logged and repaired the same sys-net/sys-firewall loop identically offline."
- REPLACE "It fails on main, passes with the change and fails again with the change reverted." WITH "It fails on main, passes with the fix and fails again after a revert."
- REPLACE "In the CI container, the whole unit suite fails the same 139 tests on main and on the branch." WITH "In the CI container, both branches fail the same 139 unit tests."

### Reader

1. This speeds up qubesd startup on systems with many qubes by changing how it checks for network loops. It saves about 0.3 seconds on a 2.9-second restart with 316 qubes, with no measurable improvement at 16 qubes.

2. Users with many qubes wait longer for qubesd to start because the loop check repeatedly scans all qubes. The cost grows quadratically with the number of qubes.

3. At load and when setting `netvm` or `default_netvm`, the check follows the upstream NetVM chain and records which qubes it has visited.

4. Following the chain avoids repeated searches through downstream qubes. The visited set follows the existing `guivm` approach and lets the walk terminate if it encounters an unrelated loop.

5. I'd check that changing `default_netvm` still catches loops involving qubes that inherit the default, that malformed configurations load as before, and that the restart improvement holds across repeated runs.

6. I skimmed these two sentences:

   > Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text, and nothing was checked by hand.

7. Yes. I'd want to see how the restart timings were measured and which loop cases the tests cover, especially since the change also affects both property setters.

## title.txt

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-netvmloop-pr-body/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Check for netvm loops by walking up the netvm chain" WITH "Walk up the netvm chain to check for loops"

### Reader

1. This is a performance optimization for detecting NetVM loops. It proposes following the chain of network providers to check for a cycle.

2. Not stated.

3. Walks up the NetVM chain to check for loops.

4. Not stated.

5. Does the new check catch every loop the old one caught, including cycles involving the default NetVM? How much time does it save on a realistic configuration?

6. None.

7. Yes. I'd want to see the performance measurements and regression tests for loop detection. The supplied text contains only the title, so I can't see that section.
