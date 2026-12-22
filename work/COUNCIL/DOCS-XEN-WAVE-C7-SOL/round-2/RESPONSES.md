# Response to the first prose pass

The second-round cut reviewer proposed seven cuts on the 149-line diff. The third-round candidate contains 154 insertions after incorporating the plan feedback.

1. Removed the repeated 10/1 split from the body paragraph. Both values remain in the coverage table.
2. Kept the 0 partial and 0 missed figures. The calibration summary records them independently, and the brief asks that the numbers remain exact.
3. Removed the repeated explanation that the six same-family entries are not cross-family.
4. Removed the lead-in to the table that lists the six IDs.
5. Removed the redundant cutoff phrase from the queued-mail row. The date remains in the column heading.
6. Removed the repeat of what qualifies as cross-family review from the model section.
7. Removed the pointer from the source-verification model row back to the counts above.

## Reader notes

- The final candidate explains why 1,024 function rows and 1,225 lead verdicts count different units. The evidence does not assign an exact cause to every row in the difference.
- The ledger table does not partition all completed chunks. The collector tracks distinct flags: whether the final ledger was noted as written in one go, and whether the accepted result was a redo. Both can apply or neither can apply. The reported counts are unchanged.
- Both of the live reproductions outside the `needs-lab` category have `code-note` verdicts. No `refuted` or `duplicate` entry contributes to that subtotal. The report keeps the category breakdown at the count level.
- Retained the IDs that the brief expressly names for the audit trail. Kept report details at status level, with no direct links to reproduction instructions.
- Verified the short commits and patch counts in the tree assembly records. Scope text already defines r44 as the full scope and r43 as the selected delta.
- The final candidate folds the model table and names the independent reviewer in the closing disclosure. It uses day-month-year dates throughout. Whitespace checks pass on the exact patch. The inline README link remains to keep the requested row to one line.
- Kept the passages the reader skimmed where they document method, exclusions, independence, or the planned refresh. The detailed exceptions are in folds, not in the lead.
