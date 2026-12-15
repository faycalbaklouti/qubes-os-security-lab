In Qube Settings, "Configure strict reset for PCI devices" never shows a device as selected, even when it has `no-strict-reset` set, and unselecting a device there changes nothing. So the option can be turned on in this window but not off again, and the window shows it as off while it is on. This is QubesOS/qubes-issues#5554, reported for R4.0 and closed unfixed when 4.0 reached end of life; it still happens with 4.3.25-1 on Qubes OS 4.3.2.

The window keeps the devices that have the option with `:` in the port id (`00:1f.3`) and compares them with port ids that use `_` (`00_1f.3`), so they never match. This keeps the port id as it is. Turning the option off now removes it instead of storing `False`, which qubesd up to 4.3.53 reads as on (QubesOS/qubes-issues#11357). A stored value is read with the values qubesd accepts as on, and the window remembers what it applied, so a second Apply in the same window works.

| Case | 4.3.25-1 | With this change | 4.3.25-1 again |
|---|---|---|---|
| The device has `no-strict-reset=True`. Open the dialog. | not selected | selected | not selected |
| Unselect it, OK, Apply. | still `no-strict-reset=True` | the option is removed | still `no-strict-reset=True` |
| No option yet. Select, Apply, unselect, Apply, in one window. | set, and still set | set, then removed | set, and still set |

The dialog for a device that has the option set, before and after:

![4.3.25-1: the device with no-strict-reset set is not selected](PROOF_RAW/shots/1-official-dialog.png)

![With this change: the device is selected](PROOF_RAW/shots/2-with-the-commit-dialog.png)

Tested on Qubes OS 4.3.2 in a nested lab with the official 4.3.25-1 package, a build of `v4.3.25-1` plus this commit made from the package's spec file, and the official package again. Adding a PCI device with "no strict reset", removing it, and saving another tab work the same in all three runs. The two new tests fail on `main` without the fix, pass with it, and fail again with the fix reverted; the settings tests go from 291 to 293 passed on `main` and from 280 to 282 on `release4.3`, where the commit cherry-picks cleanly. Logs, screenshots, scripts and package checks: [README.md](PROOF_BLOB/README.md)

Not tested: starting a qube with the device (the lab has no IOMMU), `main` on a live system (it needs a newer core-admin-client than 4.3.2 has; the change to `settings.py` is the same patch on the tag), and pointer input: a script pressed the window's own buttons.

Fixes QubesOS/qubes-issues#5554

<details><summary>Official qubes-manager 4.3.25-1</summary>

```
{{F logs/1-official.log}}
```

</details>

<details><summary>4.3.25-1 plus this commit</summary>

```
{{F logs/2-with-the-commit.log}}
```

</details>

<details><summary>Official 4.3.25-1 again</summary>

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
