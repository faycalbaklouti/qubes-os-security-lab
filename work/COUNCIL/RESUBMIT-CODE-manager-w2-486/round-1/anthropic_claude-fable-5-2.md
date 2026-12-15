1. The smallest fix is one character: add `.` to the clone dialog's name validator at `qubesmanager/clone_vm.py:83`. The diff does that and one more thing. It also adds `.` to the Qube Manager search box validator at `qubesmanager/qube_manager.py:868`, which the issue does not report. That hunk is the same missing character in the same kind of field, and the commit message names it.

2. `CloneVMDlg.__init__` owns the state: the `QRegularExpressionValidator` it sets on `self.name` at `clone_vm.py:81-85`. The name rule itself belongs to qubesd (`validate_name()` in qubes-core-admin); the GUI only filters characters. The same character class appears in these places:
   - `clone_vm.py:83` (changed)
   - `qube_manager.py:868` (changed)
   - `settings.py:513` (not changed; the field is disabled at `settings.py:519`)

   Nothing in the diff computes or schedules the same thing twice.

3. No existing helper, constant or fixture does any of this. I searched for `a-zA-Z0-9` across `qubesmanager/`. The only other hits are unrelated path and firewall patterns (`utils.py:479`, `backup_utils.py:33`, `firewall.py:45`, `firewall.py:214`). I also checked the helper list in `qubesmanager/utils.py` and the `test_qubes_app` / `clone_window` fixtures. The mock app has no qube with a dot in its name, so the new test has to add one. It does that with `_qubes[...] = MockQube(...)`, the same way `test_backup.py:34` and `test_vm_settings.py:92` add theirs. Reusing the parametrized `clone_window` fixture would mean adding a dotted qube to `TEST_VMS` for every test in the module, which is a larger change.

4. I would delete nothing. Both tests check behaviour: an edit that keeps the dot stays in the clone name, and a typed dot reaches the search box. Both fail on `main`. Neither test exercises a guard.

5. Beyond the bug, the search box now accepts `.`. Defaults, operators and existing tests are unchanged. The clone field now also accepts a leading `.`, which qubesd rejects. It already accepted a leading digit, `_` or `-`, and qubesd still validates the name, so nothing new gets through.

BLOCKING: none

NON-BLOCKING:
- `qube_manager.py:868` search box hunk: only the clone dialog was reported in qubes-issues#10433, and reviewers here want one feature per commit ([#425](https://github.com/QubesOS/qubes-manager/pull/425)) | Keep it. It is one character, the same validator class, the commit names it, and a user still can't find a dotted qube by typing its name. If a maintainer objects, drop this hunk together with `test_237_searchbox_dot` (`tests/test_qube_manager.py:744-748`).
- Commit message body, line 5: style-check WARN S6, a 40-word sentence | Split it after "is already invalid" only if the commit is amended for another reason. A force-push for wording alone isn't worth it on an unreviewed PR.
- `tests/test_clone_vm.py:215` and `tests/test_qube_manager.py:745` comments ("qube names may contain dots") | Optional: remove them. The test names already say this.

CHOICE: n/a

VERDICT: ship
