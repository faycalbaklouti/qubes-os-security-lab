1. A template can send an infinite progress value that stops Qubes Update from reading subsequent results. The patch lets the reader ignore that malformed value and continue processing updates.

2. Users updating a broken or hostile template lose subsequent results. On 4.3, the dialog reports completion but the affected row has no result icon. On `main`, the dialog stays on “Update in progress...” with Next disabled.

3. Catch `OverflowError` alongside the existing parse errors when converting progress to an integer.

4. This handles the exception that stops the reader without changing how it treats finite progress values.

5. I'd check that the reader processes a valid progress line and a final result after infinity, that other qubes still report their results, and that Next becomes available on `main`.

6. “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. The symptoms differ between 4.3 and `main`, so I'd want to see which versions were tested and whether the GUI recovered on both.
