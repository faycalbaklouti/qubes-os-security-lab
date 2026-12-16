If a qube's update agent prints `nan` as progress, qubes-vm-update stops in the terminal with `ValueError` and leaves the template running. With `--just-print-progress`, the updater GUI's line handler raises `OverflowError` on `<qube> updating inf`. A line of spaces marks that qube's update as an error (exit code 26). This requires a broken or compromised template or standalone qube.

qubes-vm-update accepts the last word of each stderr line from the agent as progress if float() parses it, even outside 0 to 100. The stderr reader raises IndexError on lines of spaces.

Now only a final word between 0 and 100 inclusive counts as progress. Other lines pass through as text.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in the CI image, with nothing checked by hand.
