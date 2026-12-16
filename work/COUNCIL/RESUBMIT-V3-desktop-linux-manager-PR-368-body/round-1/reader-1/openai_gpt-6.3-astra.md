1. Qubes Update can show a different qube’s log from the one highlighted in the progress list. The PR fixes two ways this happens: dragging between rows and selecting a qube after sorting the summary table.

2. Anyone checking update logs for multiple qubes can end up reading the wrong log. The highlight and the details pane get out of sync, or clicking a sorted summary row opens another qube’s log.

3. The details pane updates when the selection changes and gets the selected row object directly from the model. Activating a row now just selects it.

4. GTK can change the selection without activating a row. Sorting also changes row numbers, so they no longer reliably identify the original qube. Following the selection and using the row object addresses both causes.

5. I’d check that keyboard navigation updates the log, that selecting a qube from the sorted summary works even when it’s already selected in the progress list, and that clearing the selection doesn’t leave a stale log.

6. “Written with AI assistance: a user reported the bug, AI models wrote the patch, the tests and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I’d want to see both failure cases reproduced in the running GUI, especially the transition from the sorted summary back to the progress page.
