Qube names may contain dots, but the Clone qube dialog and the Qube Manager search box refuse them. A dot in the source name prevents editing the suggested clone name. The validator accepts only letters, digits, "_" and "-", so the suggested name is already invalid and QLineEdit undoes every edit that keeps the dot. The search box ignores dots, so you can't search for those qubes by their full names.

This adds "." to both validators. Qube Settings uses the same pattern, but its name field is always disabled and the rename dialog has no validator. 

<details><summary><strong>Testing and verification</strong></summary>

I tested on a Qubes OS 4.3.2 VM with the official qubes-manager 4.3.25-1, then 4.3.25 rebuilt with the fix. Before, cloning a qube named "test.dot", clicking at the end of the suggested name, pressing Backspace 7 times and typing "copy" left the name at "test.dot-clone-1", and typing "test." in the search box showed "test". After, the same keys gave "test.dot-copy", OK created the clone, and the search box kept "test.". Typing over the preselected name still works, space, "/" and "+" are still refused, and Cancel creates no qube. The unit tests pass as .gitlab-ci.yml runs them (424 passed, 1 skipped, pylint 10.00/10) and both new tests fail with the fix reverted; I didn't test on real hardware. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-manager__486-v3/README.md

The before and after screenshots show the lab's own qube names:

![Before: edit refused](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/shots/10433-before-04-edit-refused.png)

![After: name edited](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/shots/10433-after-02-name-edited.png)

</details>

<details><summary>Decisive lines</summary>

Unit tests on main with the new tests and no fix:

```
FAILED qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot - AssertionError: assert 'test.dot-clone-1' == 'test.dot-clone-10'
FAILED qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot - AssertionError: assert 'sys' == 'sys.'
2 failed
```

Unit tests with the fix:

```
======================= 424 passed, 1 skipped in 59.86s ========================
```

Live with the fix, after clicking OK:

```
clone check after ~2s:
test.dot|Halted|AppVM|fedora-44-xfce|green
test.dot-copy|Halted|AppVM|fedora-44-xfce|green
```

</details>

Fixes QubesOS/qubes-issues#10433

Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.
