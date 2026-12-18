# Context for the cut of the #1046 description

This is an edit of a posted, already reviewed description, after this review by the package maintainer (ben-grande):

> Some tables of the description are rendered as code and not as markdown table.
>
> > Testing and verification
>
> This is using benchmarks from R4.3, not R4.4. You can do both on the table.

Only these parts changed, and only they may be cut:
- the table at the top of the bold "Testing and verification" fold and the paragraph after "Medians, with min-max in
  brackets." (where each column was measured);
- the "Proof page:" line (a placeholder the publisher fills);
- the four plain folds below it ("Restart and load in qubesd, ..." and "Load of qubes.xml, ..."), which hold the
  benchmark script's output as Markdown tables.

Everything else (the three visible paragraphs, the paragraph that starts "In every session", the unit-test fold, the
"Asked for" line and the disclosure sentence) was reviewed before and stays word for word, so don't cut it. The tables
and the script output in the folds are measured data: don't edit their numbers or rows.
