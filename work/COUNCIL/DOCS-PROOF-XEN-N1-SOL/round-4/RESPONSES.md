# Round 4 responses

The Gemini 4 Neon cut pass returned `NO EDITS`. The reader restated the purpose, the bug, the three evidence tiers and the exact disclosure. The council returned `RESULT: clean` with zero open reader points. The reviewed input matches the delivered patch byte for byte.

Reader questions:

1. Git binary hunks are a transport choice in the handoff patch, not a change to tracker attributes or log content. They retain the original CRLF and trailing spaces. After test application each of the six files matched its already public original Git blob. The README links to the resulting log files.
2. The brief limits this standalone proof folder to one README and the six original logs. It does not add source, a tracker index entry, a new upstream report, or a Xen patch. The two shown commands describe the recorded run; they are not a standalone reproduction recipe.
3. The patched release conclusion is limited to matching `xen-hvmctx` dumps. The logs do not contain a post-restore guest verdict. The page does not infer why it was missing or claim a stock release run.
4. The QMP reset was logged during a passing patched-debug selftest. Its cause was not established, so the page reports the event without assigning a cause.
5. The one-slot excerpt shows a representative pair of values and includes each guest's overall verdict. The full debug logs are linked for the other slots.
6. The observed effect stayed within the guest. There was no Qubes OS package test and no claim about effects on Qubes OS users. The model table says that the original finding and fix model were not recorded, and separately identifies the patch-kit review.

The skimmed lines stay. They state the fix, exact commands, normal-use check, environment and KSM state, link the serial evidence, or give the required disclosure. This is a proof page, so the two testing sections can remain visible while the traces and model table fold separately.
