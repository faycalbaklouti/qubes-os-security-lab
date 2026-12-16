1. This fixes how `qubes-vm-update` handles malformed progress reports from a qube. Invalid numbers and whitespace can disrupt an update in the terminal or cause errors in the GUI.

2. Users updating a broken or compromised template or standalone qube can hit these failures. `nan` stops the terminal updater and leaves the template running, `inf` raises an exception in the GUI’s line handler, and a line of spaces marks the update as failed with exit code 26.

3. Only a final word representing a number from 0 through 100 inclusive counts as progress. All other lines pass through as text.

4. `float()` accepts values that aren't valid percentages, and a line of spaces has no last word. Checking for a valid percentage addresses both cases while preserving ordinary agent output.

5. I’d check that valid fractional percentages and both endpoints still work, that malformed lines reach the text output safely, and that the template shuts down normally after the update.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in the CI image, with nothing checked by hand.”

7. Yes. I’d want to see whether the tests exercised both the terminal and the GUI, and whether they verified template shutdown as well as the absence of exceptions.
