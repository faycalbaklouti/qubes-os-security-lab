# Council FINDINGS-EXP-11352-ORDER, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 29 cuts applied, 0 not found | - | - | 46 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-11352-ORDER/round-1/cut-docs.patch` (29 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The finding is in folder `02`."
- REPLACE "One commit in qubes-core-admin, tested with the stock package, with the fix and with the stock package again. It doesn't close every case, see [Fix state](#fix-state)." WITH "One commit in qubes-core-admin. See [Fix state](#fix-state) for the remaining gaps."
- REPLACE "The runs, scripts and logs are in the [proof folder][proof]. The [audit notes][notes] say how the finding came up." WITH "See the [proof folder][proof] for runs, scripts and logs, and the [audit notes][notes] for background."
- REPLACE "The time runs from the first of them to the last." WITH "Time spans the first to last packet."
- REPLACE "The restart cuts the network of the qubes behind it for a moment." WITH "The restart briefly disconnects the qubes behind it."
- REPLACE "Cases in which rules can stay behind even with the fix. Reading the code shows four of them:" WITH "Four cases where the code can leave rules behind even with the fix:"
- DELETE "The first pass found no leak in this case, and the verification pass showed one."
- REPLACE "The question was whether traffic that the firewall rules of a qube block can get through while its firewall qube starts up, shuts down, or gets a new client. The code is the one in Qubes OS 4.3.2." WITH "The audit checked whether blocked traffic could get through while a firewall qube started, shut down or gained a client on Qubes OS 4.3.2."
- REPLACE "The verification pass was a second, independent pass. Where the two passes disagree, this page gives the result of the verification pass." WITH "Where the two passes disagree, the independent verification pass takes precedence."
- REPLACE "Both recounts of the 77 runs found the counts of the proof page." WITH "Both recounts of the 77 runs matched the proof page."
- REPLACE "Those repeats aren't in this tracker, so this page gives no counts from them." WITH "The repeats and their counts aren't in this tracker."
- REPLACE "No blocked packet got through after the switch, so the first pass rated the case not observed ([proof page, row 15][row15])." WITH "No blocked packet got through after the switch ([proof page, row 15][row15])."
- DELETE "So the verdict changed to a security issue, `sec:low`."
- DELETE "It ran the same cases with the stock package, with the fix and with the stock package again."
- REPLACE "The logs of the verification pass aren't published, and the verdict rests on that proof." WITH "The verdict rests on that proof because the verification logs aren't public."
- REPLACE "When dom0 gets a request to start a qube while its net qube shuts down, `qvm-start` can fail with" WITH "During net qube shutdown, `qvm-start` can fail with"
- REPLACE "There were 2 runs with an injected failure, and in one of them every start failed." WITH "Two runs injected a failure. In one, every start failed."
- REPLACE "The IPv6 check found that the IPv6 table of the firewall qube drops forwarded traffic by default, and it sent no IPv6 traffic." WITH "The IPv6 table drops forwarded traffic by default."
- REPLACE "When dom0 gets a request to start a qube while the net qube of that qube is shutting down, `qvm-start` can fail with this message:" WITH "`qvm-start` can report:"
- DELETE "No traffic passes in this case, so it isn't a security issue."
- REPLACE "A net qube that is still shutting down counts as running, so dom0 goes on with the start." WITH "A net qube counts as running during shutdown, so dom0 proceeds with the start."
- REPLACE "Before the qube starts, qubesd writes the list of addresses connected to the net qube into the QubesDB of that net qube." WITH "Before the qube starts, qubesd writes the connected addresses to the net qube's QubesDB."
- DELETE "Nothing on the way up catches it."
- REPLACE "[dom0-env.txt](dom0-env.txt) lists the host name, boot ID, kernel and Xen version, the value of `/sys/kernel/mm/ksm/run` and four package versions, with qubes-core-dom0 4.3.53-1.fc41 among them." WITH "[dom0-env.txt](dom0-env.txt) records the system details and four package versions, including qubes-core-dom0 4.3.53-1.fc41."
- REPLACE "The test ran these steps in dom0 five times, with a delay of 0.2, 0.5, 0.7, 0.9 and 1.1 s" WITH "The test ran these steps in dom0 once per delay in the table"
- REPLACE "For each of the five starts, the qubesd journal has the same traceback, and qubesd was still active after the last one" WITH "All five starts produced the same traceback. qubesd remained active after the last one"
- REPLACE "These are the decisive lines of the first traceback, without the journal prefix" WITH "First traceback excerpt, without the journal prefix"
- REPLACE "The two logs are excerpts that begin and end with this test." WITH "Both logs cover only this test."
- REPLACE "The driver also saved the output of each `qvm-start` in a file of its own, and events.log has the same text." WITH "The driver saved each `qvm-start` output separately and in events.log."

### Reader

1. The audit checked whether firewall rules hold while a firewall qube starts or shuts down. They held in the normal cases tested, but the audit found a separate leak when a qube reconnects to a net qube that still has less restrictive rules for its address. It also documents a startup failure that produces a misleading error.

2. Users who tighten firewall rules while a qube is halted or connected elsewhere, or whose new qube inherits an old address, can have traffic pass that their current rules prohibit. The exposure lasts until the firewall loads the new rules. Separately, users starting a qube while its net qube shuts down can get an empty-response error from qubesd.

3. This change adds an advisory, an audit report and evidence for the startup failure. It documents a workaround and links to a separate qubesd patch that replaces old rules with a drop-all policy when a qube leaves, unless another running qube shares its address. The patch stopped four tested cases but left a fifth unresolved.

4. Replacing the old rules when the qube leaves gives the firewall a chance to block traffic before the address is reused. Keeping the rules for an address still in use avoids disconnecting another qube. Why the fix stops at qubesd rather than addressing the remaining firewall-service race is not stated.

5. I'd check three things before merging:

   - Does the opening recommendation to use the workaround until a release contains the fix account for the case where 242 blocked packets still passed with the fix installed?
   - Does “IPv6 traffic” under “Not covered” refer only to the startup and shutdown audit? The advisory reports an IPv6 traffic test.
   - Can a reader run the startup-failure test from the published files? The script expects `EV` and `LOGDIR` to be set, but the instructions don't say how.

6. I would have skimmed these sentences:

   - “The precondition is a running net qube that holds older rules for the address.”
   - “The window lasts seconds.”
   - “It needs older, less strict rules for the same address in a running net qube, and a slow rule load.”
   - “Pull request QubesOS/qubes-core-admin#1042, opened on 15 December 2026 and open on that day.”
   - “A bot closed QubesOS/qubes-issues#6733 as not planned on 5 August 2023, after Qubes OS 4.0 reached end of life.”
   - “Since 14 December 2026 this audit sends upstream only verified security issues.”
   - “Where the two passes disagree, the independent verification pass takes precedence.”
   - “No fuzzing was done.”
   - “The table comes from events.log.”
   - “The test machine is shared, so the test qubes had unique names there.”
   - “The driver saved each `qvm-start` output separately and in events.log.”

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one if available, primarily to check why the fifth case still leaks with the fix and whether the workaround covers it.
