If a qube's update agent prints `nan` as progress, qubes-vm-update stops in the terminal with `ValueError` and leaves the template running. With `--just-print-progress`, the updater GUI's line handler raises `OverflowError` on `<qube> updating inf`. A line of spaces marks that qube's update as an error (exit code 26). This requires a broken or compromised template or standalone qube.

qubes-vm-update treats the last word of each line on the agent's stderr as progress if float() accepts it. That includes nan, inf and values outside 0 to 100. A line of only spaces raises IndexError in the stderr reader.

Now only a number from 0 to 100 at the end of a line counts as progress. All other lines pass through as text.  

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in the CI image, with nothing checked by hand.
