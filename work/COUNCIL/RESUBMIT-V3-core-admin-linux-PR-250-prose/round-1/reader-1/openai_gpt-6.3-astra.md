1. A broken or compromised qube can disrupt the updater by sending malformed progress reports. The change restricts progress to numbers between 0 and 100 and treats everything else as text.

2. Users updating a broken or compromised template or standalone qube can see the terminal updater crash and leave the template running, the GUI's progress handler raise an exception, or an update incorrectly marked as failed.

3. It checks that the last word on a line is a number in the inclusive range 0 to 100 before treating it as progress. Other lines pass through as text.

4. `float()` accepts values that aren't valid progress percentages, and looking up the last word fails on whitespace-only lines. Checking the input in the stderr reader addresses both problems before they reach the progress handlers.

5. I'd check that valid fractional progress and both endpoints still work, that malformed lines reach the text output without triggering another exception, and that the template shuts down normally after the update.

6. “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in the CI image, with nothing checked by hand.”

7. Yes. I'd want to see whether the tests exercised both the terminal and GUI paths and confirmed that the template no longer stays running.
