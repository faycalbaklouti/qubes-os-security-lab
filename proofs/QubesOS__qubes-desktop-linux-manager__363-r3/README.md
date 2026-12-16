# qubes-desktop-linux-manager#363: Qubes Update after an infinite progress value

Qubes Update stops showing the results of an update when a qube's update agent reports an infinite progress value. The fix catches `OverflowError` in the clause that already skips progress lines it can't parse, so the reader goes on to the next line.

The branch has two commits: the one-line fix, then the test that needs it. Its tree is `f97668588633a3800c426f279ca6a8b58eba5f47`, the same tree as the revision `5d114996` that the live run below installed. Only the commit layout and the messages differ.

## Live run on Qubes OS 4.3.2

The full run is on its own page: [QubesOS__qubes-desktop-linux-manager__363-r2](../QubesOS__qubes-desktop-linux-manager__363-r2/README.md). It ran on bare-metal Qubes OS 4.3.2 with the change backported onto `v4.3.26`, because a dom0 package built from `main` doesn't install on 4.3. Two throwaway templates reported 10, inf, 50, 100 and 25, 50, 75, 100 as progress.

| `qubes-update-gui`, both templates | official `4.3.26-1` | `4.3.26` + this change |
|---|---|---|
| GUI log | `OverflowError: cannot convert float infinity to integer` | no traceback |
| row of the template that reported inf | stays at 10%, no result icon | result icon |
| update with only finite values | result icon | result icon |

The decisive lines of its run log, official package:

```
   GUI log: Exception in thread Thread-2 (read_stderrs):
   GUI log: Traceback (most recent call last):
   GUI log: OverflowError: cannot convert float infinity to integer
```

With the change the log has no traceback. On 4.3 the dialog still reaches "Update finished" with Next enabled. On `main` the page instead stays at "Update in progress..." with Next disabled, as a container test on the 363-r2 page shows (`unit-and-ci.txt` there).

The screenshots are [363-official-again-mixed.png](../QubesOS__qubes-desktop-linux-manager__363-r2/363-official-again-mixed.png) and [363-patched-mixed.png](../QubesOS__qubes-desktop-linux-manager__363-r2/363-patched-mixed.png). The logout dialog in the second one came from another test session on the same screen. It covers neither row.

## Unit test and CI

`unit-and-ci.txt` holds the runs in the repository's CI image. The fix commit alone passes the existing suite: 446 passed, 1 skipped. With the test commit, 447 passed, 1 skipped. Pylint gives 10.00/10, and mypy and black are clean on both commits. The new test fails on the code of `main`, passes on the branch and fails again with the fix commit reverted. `main` itself gives 446 passed, 1 skipped.

The CI ran on commits `b6207a7` and `e942a20`. Their messages were reworded afterwards (commits `981a1f8` and `bbe28c2`), and the trees are the same.

## Not covered

A real update with network access. Finite values outside 0-100 aren't part of this change, and they don't stop the reader.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the tests, with nothing checked by hand.
