If a qube's update agent prints `nan` as progress, the terminal run of qubes-vm-update stops with `ValueError: cannot convert float NaN to integer` and leaves the template running. With `--just-print-progress`, an `inf` reaches the updater GUI as `<qube> updating inf`, and the GUI's line handler raises OverflowError on that line. A line of only spaces makes that qube's update end as an error, with exit code 26. This only happens with a broken or compromised template or standalone qube.

The cause is how qubes-vm-update reads the agent's stderr. It takes the last word of each line as progress whenever float() accepts it, so nan, inf and numbers outside 0 to 100 count as progress too. A line of only spaces raises IndexError in the stderr reader.

With this change, a line counts as progress only if it ends in a number from 0 to 100. Any other line is passed on as text, like other non-progress lines. Normal agent progress (0.00 to 100.00) is unchanged. The test is in its own commit.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 with vmupdate built from main, then from this fix, then from main again. One test template had an agent that prints odd values, and the other printed 25/50/75/100. Both runs on main showed the failures above. With the fix, the run exits 0, shows progress 0, 20, 40 and 100, and ends with `done no_updates`. When both templates printed normal progress, all three runs printed the same 36 lines.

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

./run-tests.sh: main `2 failed, 59 passed`; this PR `61 passed`; fix reverted `2 failed, 59 passed`.

</details>

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in the CI image, with nothing checked by hand.
