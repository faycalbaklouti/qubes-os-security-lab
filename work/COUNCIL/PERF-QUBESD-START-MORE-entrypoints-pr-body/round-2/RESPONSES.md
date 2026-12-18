# PERF-QUBESD-START-MORE-entrypoints-pr-body, prose round 2: answers

Critic: openai/gpt-6.3-astra (cut and reader, body and title), RESULT clean with 0 open reader points. Author: anthropic/claude-opus-5-5.
Input: body.holdfix.md, the judged body with its summarize2.py tables turned from ```text fences into Markdown tables (hold fix, plan in COUNCIL/PERF-QUBESD-START-MORE-holdfix/round-1). Rendered with GitHub's POST /markdown (gfm): every converted table is a table with its source rows, the other code blocks stay code.
Final text: pr/entry-points/body.final.md (body.final2.md locally), the cut text minus the rejected cuts below; no new wording. style-check 0 FAIL, one WARN (the one-sentence disclosure, its form is fixed).

Cuts taken word for word: 2 (where the reads come from), 3 (reparsing), 4 (shared cache, 20 to 4, b02b513c kept as its own sentence), 5 (split), 6 (that branch), 8 (rotating order), 9 (sizes are in the table).
Cuts rejected:
- 1 "At startup, qubesd reads ...": puts a frame before the point (D0 T1); the original opens on the main clause.
- 7 "Each fresh process imports ...": drops which runs the sentence is about ("For the import and load runs"), so a reader can't tell it from the restarts.
- 10 "Both packages matched main": wrong, one of the two packages is main. The original says each installed package gives the same output as main.
- 11 "had 139 failures in common. Only main also failed": less clear than the original two sentences.
Title: no cut.
Reader: 5, new entry points: qubes-core-dom0 updates restart qubesd, stated in the body; a package that adds a VM class while qubesd runs is the untested case, stated. The full restart is the first Testing row and within noise, stated. 6, the b02b513c sentence stays: it explains the R4.3 arm. The disclosure stays. 7: answered by the Testing spoiler and the unit test fold.
