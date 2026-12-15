After "Apply Changes", Global Config shows the old value again for three settings although the new value was saved: the "Dom0 update proxy", the "check for updates" exceptions when there were none before, and the two memory fields. For the exceptions and the memory fields, the next Apply on the same page also undoes the change.

The first two are QubesOS/qubes-issues#8753. It was closed in July as probably fixed in 4.3 or by #319, but it still happens with 4.3.26 on Qubes OS 4.3.2, and the code is the same on `main`.

The page is reset to its initial values after every save, so a handler has to record what it saved as the new initial value. These three didn't; this adds that line to each.

| Case | 4.3.26-1 | With this change | 4.3.26-1 again |
|---|---|---|---|
| Change "Dom0 update proxy" to `sys-net`, Apply. | `qubes-prefs updatevm` is `sys-net`, the list shows `sys-firewall` | the list shows `sys-net` | as before |
| No exception yet. Tick "except the following qubes", add a qube, Apply, then Apply again. | The box unticks itself and the list is hidden. The second Apply removes the exception. | The box stays ticked and the exception is kept. | as before |
| Set "Minimum qube memory" to 250, Apply. Then change the dom0 field, Apply. | The field shows 190 again. The second Apply writes 190 back. | The field shows 250 and the file keeps 250. | as before |

The update proxy after `sys-net` was applied, before and after:

![4.3.26-1: sys-net was applied, the list shows sys-firewall](PROOF_RAW/shots/1-official-update-proxy.png)

![With this change: the list shows sys-net](PROOF_RAW/shots/2-with-the-commit-update-proxy.png)

The exceptions after the first Apply, before and after (the red notice is about a policy file of the test system):

![4.3.26-1: the box is unticked and the list is hidden](PROOF_RAW/shots/1-official-exceptions.png)

![With this change: the box is ticked and the qube is listed](PROOF_RAW/shots/2-with-the-commit-exceptions.png)

Tested on Qubes OS 4.3.2 in a nested lab with the official 4.3.26-1 package, a build of `v4.3.26` plus this commit made from the package's spec file, and the official package again. Adding an exception next to existing ones, removing one, and "Reset" after an Apply work with the change; Reset now goes back to the applied value instead of the one from before the Apply. The three tests fail on `main` without the fix, pass with it, and fail again with the fix reverted; the full suite goes from 355 to 356 passed on `main` and from 301 to 302 on `release4.3`, where the commit cherry-picks cleanly. The memory test couldn't see the problem before: its mock handed out its own dictionary, so the "initial" values changed with every save; it returns a copy now. The branch merges cleanly with #345, which changes the same function. Logs, screenshots, scripts and package checks: [README.md](PROOF_BLOB/README.md)

Not tested: `main` on a live system (it needs a newer core-admin-client than 4.3.2 has; the change to the two source files is the same patch on the tag), and pointer or keyboard input: a script set the fields and pressed the tool's own buttons.

Fixes QubesOS/qubes-issues#8753

<details><summary>Official qubes-desktop-linux-manager 4.3.26-1</summary>

```
{{F logs/1-official.log}}
```

</details>

<details><summary>4.3.26 plus this commit</summary>

```
{{F logs/2-with-the-commit.log}}
```

</details>

<details><summary>Official 4.3.26-1 again</summary>

```
{{F logs/3-official-again.log}}
```

</details>

<details><summary>Unit tests</summary>

```
{{F logs/unit-tests.log}}
```

</details>

Written with AI assistance.
