# Batch 3 audit (partial)

One of eight requested groups has a source-level reliability verdict. The other seven were not assessed because their requested verification concerned security-boundary bypasses or validating attack reproductions. An unassessed group has no verdict or tag.

## Q44-G-0161-03 + Q44-G-0161-04: `confirmed-source` `[bug:low]`

- `Q44-G-0161-03`: In `qubesappmenus/__init__.py`, `desktop_name()` adds a prefix and VM name, and `write_desktop_file()` opens the generated path. The creation loop does not handle `ENAMETOOLONG`. `main()` also has no per-VM exception handler around the update call. These paths agree in R4.4 and R4.3.
- `Q44-G-0161-04`: The install and uninstall calls pass accumulated filenames to one subprocess per batch and catch `CalledProcessError`, not an `OSError` raised when the subprocess cannot start. Removal calls the helper before deleting the local app-menu directory. This order is the same in both trees, even though R4.4 adds a later cleanup step.
- The archived R4.4 log records `ENAMETOOLONG` from `appmenus_create()` and `E2BIG` from both `appmenus_create()` and `appmenus_remove()`. The harness imports the checked-out implementation and uses real filesystem and process-launch calls, but substitutes Qubes dependencies, VM objects and `xdg-desktop-menu`. It calls the methods directly, not the bulk CLI or the VM-removal entry point. No live run, R4.3 run or harness rerun was performed.
- No matching report was found in the local `docs/submissions.md` index. This was not an upstream search.

## Not assessed

| Group |
| --- |
| `Q44-G-0164-01` + `Q44-G-0164-02` |
| `Q44-G-0167-01` |
| `Q44-G-0162-01` |
| `Q44-G-0008-01` + `Q44-G-0008-03` |
| `Q44-G-0009-01` |
| `Q44-G-0031-02` |
| `Q44-G-0083-02` |
