Qubes Update can show the wrong log for the highlighted qube in the progress list. Pressing on one row and releasing over another moves the highlight but leaves the details pane on the previous qube. After sorting the summary table by a column, clicking a qube returns to the progress page and shows another qube's log.

The pane updated only on `row-activated`, which GTK emits only if the press and release occur on the same row. The pane also looked up qubes by row number. Sorting the shared list store in the summary table makes those numbers point at other qubes.

The pane now follows the selection's `changed` signal and takes the row object from the model. Row activation now only selects the row, including from the summary table.

[collapsed: Testing and verification]

[collapsed: Unit tests and CI]

Fixes QubesOS/qubes-issues#10117

Written with AI assistance: a user reported the bug, AI models wrote the patch, the tests and this text, ran all tests and reviewed the code, with nothing checked by hand.
