# PERF-QUBESD-START-MORE-sortkey-pr-body, prose round 2: answers

Critic: openai/gpt-6.3-astra (cut and reader, body and title), RESULT clean with 0 open reader points. Author: anthropic/claude-opus-5-5.
Input: body.holdfix.md, the judged body with its summarize2.py tables turned from ```text fences into Markdown tables (hold fix, plan in COUNCIL/PERF-QUBESD-START-MORE-holdfix/round-1). Rendered with GitHub's POST /markdown (gfm): every converted table is a table with its source rows, the other code blocks stay code.
This round also covers the clause added after round 1 about test_120_remotevm_sorted_after_dom0 ("compares a remote qube named before dom0 with dom0 both ways, sorts reversed input and reloads qubes.xml"): it was in the reviewed body, neither cut nor reader raised a point on it, and it matches the test in commit 94482949 (FACTS.md). Final text: pr/sort-key/body.final.md, the cut text minus the rejected cuts below; no new wording. style-check 0 FAIL, one WARN (the disclosure).

Cuts taken word for word: 2 (one key), 4 (the tests sentence, merged), 5, 6, 7, 8, 9, 10.
Cuts rejected:
- 1 "#1046 removes most of these sorts by avoiding them for name lookups": breaks the thread from the previous sentence (D0 T2) and reads as if #1046 had no other effect; the original subject picks up "these sorts".
- 3 "because policy filters only drop qubes": drops "and preserve their order", which is the reason the second sort can go and ben-grande's condition on #855.
Title: no cut.
Reader: 5, subclasses: BaseVM and AdminVM define sort_key, every other class inherits BaseVM's; the RemoteVM case has test_120 and test_003. The 0.1 s after #1046: the restart medians with #1046 differ by 119 ms, but their ranges overlap (2322-2549 vs 2182-2391); the import and load row with #1046 has ranges that don't overlap (725-801 vs 678-733), which is why the body says "about". 6, the tests sentence stays (ben's condition); the disclosure stays. 7: hardware, runs and spread are in the Testing spoiler.
