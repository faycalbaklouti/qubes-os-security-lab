# Council PERF-QUBESD-START-MORE-netvmloop-pr-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 47 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/PERF-QUBESD-START-MORE-netvmloop-pr-body/round-1/cut-body.pre-council.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "At load, qubesd checks every qube that has a netvm for a netvm loop by testing whether its netvm is in `get_vms_connected_to()`." WITH "At load, qubesd checks each qube with a netvm for loops by looking for its netvm in `get_vms_connected_to()`."
- REPLACE "That call collects every qube downstream of the qube, and each step reads netvm on all qubes. So the check grows with the square of the number of qubes." WITH "It collects all downstream qubes, reading every qube's netvm at each step. This makes the check quadratic."
- REPLACE "With 316 qubes, 300 of them behind sys-firewall, one qubesd start reads the netvm default 187,270 times." WITH "With 316 qubes (300 behind sys-firewall), qubesd reads the netvm default 187,270 times per start."
- REPLACE "After #1046, this is the largest remaining cost of a start, apart from the block extension's handler that #1047 changes." WITH "After #1046, only the block extension's handler (#1047) costs more at startup."
- REPLACE "This PR walks up the netvm chain of the netvm instead and looks for the qube there. It keeps a set of the qubes it has seen, like the guivm loop checks do." WITH "Instead, follow the netvm chain from the netvm back toward the qube, tracking visited qubes in a set as the guivm loop checks do."
- REPLACE "The load check uses the new walk, and so do the netvm and default_netvm setters, which ran the same membership test at runtime." WITH "The load check and the netvm and default_netvm setters all replace the same membership test with this walk."
- REPLACE "The answer is the same, and the walk stops at a loop that doesn't pass through the qube, as the old search does." WITH "Like the old search, the walk stops at a loop that excludes the qube."
- DELETE "The messages, the repair at load and `get_vms_connected_to()` itself are unchanged."
- REPLACE "With 316 qubes this saves about 0.3 s of a 2.9 s restart, and with 16 qubes it saves nothing." WITH "This saves about 0.3 s of a 2.9 s restart with 316 qubes and nothing with 16."
- REPLACE "On R4.3 it is release4.3 d092db8b, and the R4.3 arm is that commit with the three commits cherry-picked, which apply cleanly." WITH "On R4.3 it is release4.3 d092db8b, onto which all three commits cherry-pick cleanly."
- REPLACE "I ran 5 rounds, and in each round every arm got 1 untimed and 10 timed restarts, with the order of the arms rotated." WITH "Each of 5 rounds gave each arm 1 untimed and 10 timed restarts, rotating the arm order."
- REPLACE "Every row has 50 runs per arm. The one exception is plain release4.3 with 316 qubes, which has 49, because one run printed no result while another test lane replaced packages on that machine." WITH "Each row has 50 runs per arm except plain release4.3 with 316 qubes (49). One run printed no result during a concurrent package replacement."
- REPLACE "I also loaded a qubes.xml offline in which sys-net and sys-firewall use each other as netvm. Both arms log the same message and break the loop the same way." WITH "Loading a mutual sys-net and sys-firewall netvm loop offline produced the same message and repair on both arms."
- REPLACE "I did not test a qubesd restart on bare metal, or the installed qubesd service starting from a qubes.xml with a loop. The offline load runs the same load check." WITH "I didn't test bare-metal restarts or an installed qubesd starting with a netvm loop. The offline load runs the same check."

### Reader

1. This speeds up qubesd startup on systems with many qubes. It replaces a search through all downstream qubes with a walk up the netvm chain to detect network loops.

2. Users with many qubes pay for repeated scans of the entire domain collection at startup. With 316 qubes, the check reads the netvm default 187,270 times. The measured saving is about 0.3 seconds on a 2.9-second restart, with no gain at 16 qubes.

3. The load check and both the `netvm` and `default_netvm` setters follow the proposed provider's netvm chain, keeping a set of visited qubes to terminate the walk.

4. A loop involving the qube exists if its proposed provider leads back to it. Following that chain avoids enumerating unrelated downstream qubes and follows the existing guivm loop-checking pattern.

5. I'd check that changing `default_netvm` still catches loops through qubes that inherit the default, that an existing unrelated loop terminates the walk without a false positive, and that loading a configuration with a loop produces the same result as before.

6. I would have skimmed these sentences:

   > After #1046, only the block extension's handler (#1047) costs more at startup.

   > Asked for in https://github.com/QubesOS/qubes-core-admin/pull/1046#issuecomment-7837353740.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.

7. Yes. I'd want to see how consistently the restart time improved across runs and which loop configurations the tests covered, particularly when changing the default netvm.
