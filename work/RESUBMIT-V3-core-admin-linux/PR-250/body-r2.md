If a qube's update agent prints `nan` as progress, qubes-vm-update stops in the terminal with `ValueError` and leaves the template running. With `--just-print-progress`, the updater GUI's line handler raises `OverflowError` on `<qube> updating inf`. A line of spaces marks that qube's update as an error (exit code 26). This requires a broken or compromised template or standalone qube.

qubes-vm-update treats the last word of each line on the agent's stderr as progress if float() accepts it. That includes nan, inf and values outside 0 to 100. A line of only spaces raises IndexError in the stderr reader.

Now only a number from 0 to 100 at the end of a line counts as progress. All other lines pass through as text.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I ran vmupdate built from main, then the fix, then main again. One template's agent printed odd values, the other 25/50/75/100. Both runs on main showed the failures above. With the fix, the run exits 0, shows progress 0, 20, 40 and 100, and ends with `done no_updates`. When both templates printed normal progress, all three runs printed the same 36 lines.

I fed each run's output to the GUI's line handler from qubes-desktop-linux-manager 4.3.26. It raised OverflowError only on main's output. I didn't run the GUI window or `qubes-dom0-update --just-print-progress`. In the CI image, black, pylint and mypy are clean on each commit. The new test fails on main's code and also with the fix reverted. Full logs are at PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

main, odd values, terminal bars:
```
exit code 1
ValueError: cannot convert float NaN to integer
when qubes-vm-update returned: test-upd-odd Running
```

main, a line of only spaces, `--just-print-progress`:
```
exit code 26
test-upd-odd done error
```

fix, same runs:
```
exit code 0
test-upd-odd updating 20.0
test-upd-odd updating 40.0
test-upd-odd updating 100.0
test-upd-odd done no_updates
```

GUI line handler on main's output:
```
raises OverflowError: cannot convert float infinity to integer  <- test-upd-odd updating inf
```

./run-tests.sh: main with the new test `2 failed, 59 passed`; this PR `61 passed`; this PR with the fix reverted `2 failed, 59 passed`.

</details>

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in the CI image, with nothing checked by hand.
