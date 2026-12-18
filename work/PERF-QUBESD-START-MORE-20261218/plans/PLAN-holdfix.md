# Hold fix: tables shown as code in three PR bodies

Problem. ben-grande wrote on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC) that tables in our description "are
rendered as code and not as markdown table". Our three new bodies repeat that form: pipe rows from summarize2.py inside
```text fences, with no |---| separator, so GitHub shows them as code. Entry points has three such blocks (the restart
fold and the two in the import and load fold). Sort key has one (the restart fold). Netvm loop has one (the restart
fold) and is already open as QubesOS/qubes-core-admin#1049 with that body. The pre-judge also found one clause in the
sort key body (what test_120_remotevm_sorted_after_dom0 checks) that no other model family reviewed after prose round 1.

Options.
A. Turn each fenced pipe block into a real Markdown table: same header and rows, a |---| separator, no fence. The
   command that made it stays as one short code span in the sentence above. Numbers are unchanged, byte for byte.
B. Drop the restart folds, because their medians already appear in the Testing and verification table. That loses the
   dom0 load column, the only place that shows the host was quiet during each arm, which the brief asked to record.
C. Keep the code fences. That ignores what ben asked for on #1046.

Choice: A for all five blocks. ben asked for Markdown tables, and the judge asked for exactly this. B would hide the load
evidence, and C repeats the form he flagged. Other ```text blocks stay as code: cProfile lines, pytest output and the
loop-at-load log are program output, not tables, and GitHub renders them correctly as code.

Per item.
- Entry points (new-pr, held): convert three blocks. Nothing else changes. Prose round 2 of
  PERF-QUBESD-START-MORE-entrypoints-pr-body on the whole final body and the title, then style-check, then requeue.
- Sort key (new-pr, held): convert one block. Prose round 2 of PERF-QUBESD-START-MORE-sortkey-pr-body on the whole final
  body and the title, which also covers the test_120 clause added after round 1. Answer it in RESPONSES.md, style-check,
  update the body hash in the item.
- Netvm loop (posted as #1049): convert one block in a copy of the posted body (posted sha256 c105c3bd). Prose round 2 of
  PERF-QUBESD-START-MORE-netvmloop-pr-body, style-check, and a new pr-body-edit item for #1049 with "priority":
  "maintainer". The posted text is changed in place, with no comment, since nobody has quoted it yet.
- #1046's own body belongs to lane REV-1046-BEN-20261218; I don't touch it and only mention it in the notes.

Not changed: code, branches, bundles, trees, titles, proof folders and the disclosure sentence. The proof READMEs were
judged separately and aren't part of these holds.

Check: each converted table renders as a table (a header row followed by |---|), and a diff of old and new bodies
touches only the fence lines and the added separator lines.

Choice after plan round 1 (gpt-6.3-astra, answers in COUNCIL/PERF-QUBESD-START-MORE-holdfix/round-1/RESPONSES.md):
A for all five blocks, plus the #1049 sentence reworded so the 16-qube claim names the load run it comes from, a
check with GitHub's renderer, and a live freshness check of #1049 before the edit.
