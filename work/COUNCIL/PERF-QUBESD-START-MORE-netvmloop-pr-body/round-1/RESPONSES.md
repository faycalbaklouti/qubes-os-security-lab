# PERF-QUBESD-START-MORE-netvmloop-pr-body, prose round 1: answers

Critic: openai/gpt-6.3-astra (cut and reader), RESULT clean with 0 open reader points. Author: anthropic/claude-opus-5-5. Final
text: body.final.md, style-check 0 FAIL (one WARN, the one-sentence disclosure).

Cuts: all 14 taken, with these changes in the final text:
- "Instead, follow the netvm chain from the netvm back toward the qube" changed the direction: the walk goes up the
  chain from the netvm and looks for the qube. It now reads "The check now walks up the netvm chain from the netvm and
  looks for the qube there, ..." (also style-check T6).
- The first paragraph leads with what is slow (style-check lead and T1) and keeps the cut's facts.
- The sentence about #1047 that the reader skimmed is deleted. "Asked for in" stays as the link to the request, and
  the disclosure stays.
- Restored facts that the writer had dropped from the fact sheet: KSM off on the lab host, in the lab dom0 and in the
  bare-metal dom0; 4 of the 316 qubes running; main failing one unit test more than the branch.
- The disclosure is in the comma form used on #1046.

Reader:
- 5, default_netvm through a qube that inherits it: the TC_90_Qubes test refuses it, on main and with the change. An
  unrelated loop: test_148_netvm_loop_elsewhere_at_load. Loading a loop: the "Loop at load" fold shows the same message
  and repair as main.
- 6, skimmed sentences: the #1047 sentence is deleted; "Asked for in" and the disclosure stay.
- 7, consistency of the restarts: min-max in the table, the load before the runs in the restart fold. Loop
  configurations: the unit test paragraph names them.
