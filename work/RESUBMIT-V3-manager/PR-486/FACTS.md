# FACTS: QubesOS/qubes-manager#486 (for the PR description)

Title (unchanged): Accept dots in the clone name and search fields [bug:low]
Kind: bug, low priority. No security claim.

## What breaks
- The Clone qube dialog won't let you edit the suggested name when the source qube's name contains a dot. Qube names may
  contain dots (for example a qube named debian-12.1-dvm).
- Typing a dot in the Qube Manager search box does nothing, so you can't search for such a name with its dot.
- Reported by a user: QubesOS/qubes-issues#10433.

## Cause
- Both fields have a validator that accepts only letters, digits, "_" and "-".
- The suggested clone name (for example "my.vm-clone-1") is already invalid. QLineEdit undoes an edit that makes the text
  invalid only when the text before it was valid; the dialog fills in the name before it installs the validator, so the
  field starts out counted as valid and every edit that keeps the dot is undone. Typing over the preselected name works,
  which is why the issue looked intermittent.

## The change
- "." is added to both validators (clone_vm.py and the search box in qube_manager.py), one character each.
- Qube Settings' name field has the same pattern but is always disabled; renames go through a dialog without a
  validator. It is left alone.

## Commits
- "Accept dots in the clone name and search fields" (the fix)
- "tests: cover dots in the clone name and search fields" (two tests that fail without the fix)

## Testing and verification (all of it belongs in the testing fold)
- Live, on Qubes OS 4.3.2 in a virtual machine (Xen 4.19.6), real XFCE session on dom0's display, scripted mouse and
  keyboard input. Official qubes-manager 4.3.25-1 against 4.3.25 rebuilt with this commit (the changed lines are the same
  on main and release4.3). From the published live record (proof page, linked).
- Before (official 4.3.25-1): clone a qube named "test.dot", click at the end of the suggested name, Backspace 7 times,
  type "copy": the name stays "test.dot-clone-1". Typing "test." in the search box shows "test".
- After (with the commit): the same keys give "test.dot-copy" and OK creates the clone; the search box keeps "test.".
- Normal use with the commit: typing over the preselected name still works; space, "/" and "+" are still refused; Cancel
  creates no qube.
- Unit tests, run as .gitlab-ci.yml runs them (Fedora 41 container): fix commit 422 passed, 1 skipped; tests commit
  424 passed, 1 skipped; pylint 10.00/10. With the fix commit reverted, both new tests fail.
- Not tested: real hardware (the live run used a nested lab).
- The qube names in the excerpts are role names; the screenshots show the lab's own names (test qube "e2e-if3.dot").
- Proof page: PROOF_URL

Screenshots (full screen, from the live record; embed both, before then after):
- Before, the name did not change: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/shots/10433-before-04-edit-refused.png
- After, the name was edited: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/shots/10433-after-02-name-edited.png

## Decisive lines for the trace folds (verbatim from the logs; role names for qubes)

Unit tests, main with only the new tests (the fix reverted):
```
FAILED qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot - AssertionError: assert 'test.dot-clone-1' == 'test.dot-clone-10'
FAILED qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot - AssertionError: assert 'sys' == 'sys.'
2 failed
```
Unit tests with the fix:
```
======================= 424 passed, 1 skipped in 59.86s ========================
```
Live, with the commit, after clicking OK in the clone dialog:
```
clone check after ~2s:
test.dot|Halted|AppVM|fedora-44-xfce|green
test.dot-copy|Halted|AppVM|fedora-44-xfce|green
```

## References
Fixes QubesOS/qubes-issues#10433
