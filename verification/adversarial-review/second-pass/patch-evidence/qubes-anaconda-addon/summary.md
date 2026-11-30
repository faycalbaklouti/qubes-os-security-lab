# qubes-anaconda-addon: fixes for the review of the Firstboot USB keyboard commit

Repository `/srv/qubes-lab/tcb/remaining-dom0-srpms/qubes-anaconda-addon`, branch `fix/security-hardening`, base `origin/main` = `d19b7de` (version 4.3.4).
Review: `/srv/qubes-lab/runs/2026-11-30-hostile2/review/k3-fable.md`, claim DOM0-REM-01.

What changed, in plain words:

1. The series no longer touches the "Preload disposable qubes" box. The old commit (`dcb20ba`) also changed which value `refresh()` uses to pre-tick that box. That has nothing to do with the USB keyboard bug, and it is gone.
2. Leaving the Qubes OS screen now saves the "Automatically accept USB keyboard" box exactly as the user sees it, also while it is greyed out because "Use a qube to hold all USB controllers" is unticked. The old commit saved `get_selected()`, which reads "not ticked" for a greyed-out box. So unticking sys-usb, leaving the screen, coming back and ticking sys-usb again found the keyboard box empty, and the detected USB keyboard was dropped without the user noticing.
3. The core fix stays: `QubesOsSpoke.apply()` stores `allow_usb_keyboard` from the checkbox. Upstream never read the box, so unticking it, or ticking it when no USB keyboard was detected, had no effect.

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| Drop the unrelated disp_preload hunk in `refresh()` from the series | Scratch checks, not committed: `scratch-checks/check_no_disp_preload_hunk.sh` and `scratch-checks/test_refresh_preload_like_upstream.py` | FAIL on dcb20ba: the series changes `set_selected(self.qubes_data.disp_preload_available)` to `set_selected(self.qubes_data.disp_preload)`; refresh check `1 failed` | PASS on 5214c9d: no disp_preload line changed; refresh check `1 passed`, same result as upstream origin/main (log 06) | `logs/04-disp_preload-hunk_before-dcb20ba.log`, `logs/05-disp_preload-hunk_after-final.log`, `logs/06-upstream-main_disp_preload-refresh.log` |
| Keep the core fix: `QubesOsSpoke.apply()` saves the USB keyboard box into `allow_usb_keyboard` | `tests/test_qubes_os_spoke.py`: `test_apply_saves_an_unticked_box[choice_allow_usb_keyboard-AllowUsbKeyboard]`, `test_apply_saves_the_usb_keyboard_box_as_shown[undetected-user-ticks]`, `[box-then-sys-usb-unticked]`, `test_usb_keyboard_box_survives_leaving_and_reticking_sys_usb[keyboard-box-unticked]` | FAIL on upstream origin/main d19b7de: `4 failed, 5 passed` (unticking is ignored: `assert True is False`; ticking with no keyboard detected is ignored: `assert False is True`) | PASS on 5214c9d: `9 passed` | `logs/01-upstream-main_keyboard-tests.log`, `logs/03-final-branch_keyboard-tests.log` |
| Fix the lock-out: `apply()` saves the tick the user sees (`widget.get_active()`), not `get_selected()`, so unticking sys-usb, leaving, coming back and re-ticking it keeps the keyboard box | `test_apply_saves_the_usb_keyboard_box_as_shown[sys-usb-unticked]`, `test_usb_keyboard_box_survives_leaving_and_reticking_sys_usb[keyboard-box-ticked]` | FAIL on dcb20ba: `2 failed, 7 passed` (a greyed-out ticked box is saved as False; after re-ticking sys-usb the box is empty: `AssertionError: box changed`) | PASS on 5214c9d: `9 passed` | `logs/02-branch-before-dcb20ba_keyboard-tests.log`, `logs/03-final-branch_keyboard-tests.log` |

## Tests that fail only on the branch

None. Upstream `origin/main` has no test modules at all: `git ls-tree` finds no test file, and a whole-repository `pytest` run there reports "no tests ran" (exit status 5). On the final branch the whole-repository run passes 9 of 9 (`logs/07-existing-tests_upstream-vs-branch.log`).

## Patch export and apply proof

- `qubes-anaconda-addon.patch` (11252 bytes, sha256 `eecdcfdd6278349d769de5edf48e8abe85245627a734822d637f3beaf2066d2c`, 1 commit) is `git format-patch --stdout origin/main..fix/security-hardening`.
- On a fresh worktree at `origin/main` (`d19b7de`): `Applying: Save the USB keyboard choice made on the Qubes OS screen`, then `git am exit status: 0`. The resulting tree equals the branch tree (`c1f7412c65f8c3cdab1924641040bb0e92612813`), and the 9 tests pass there (`logs/08-git-am_patch-applies.log`).

## Final commit list

```
$ git log --oneline origin/main..fix/security-hardening
5214c9d Save the USB keyboard choice made on the Qubes OS screen
```

## Notes

- One commit for one behaviour: `dcb20ba` was amended (author kept), so the series never contains the lock-out state. The trailer `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` appears once, at the end of the message.
- The new `tests/test_qubes_os_spoke.py` loads the real `gui/spokes/qubes_os.py` with stubs for GTK, anaconda, dasbus and pyudev. It builds the real `QubesOsSpoke` with its real check box classes and dependency wiring, and it drives `refresh()` (screen shown), user clicks (a greyed-out box cannot be clicked) and `apply()` (screen left). It replaces the AST cut-out test `tests/test_dom0_rem01_usb_keyboard.py` that `dcb20ba` had added. That test's three checks (the keyboard, mouse and preload boxes are saved when unticked) are kept as `test_apply_saves_an_unticked_box[...]`.
- Why the fix saves the tick instead of using the guard the review suggested ("write the keyboard choice back only while the box is sensitive"): with that guard, a user who unticks the keyboard box and then unticks sys-usb finds the box ticked again on return. The guard variant fails 2 of the 9 tests (`logs/09-design-check_sensitivity-guard-variant.log`). It is not shipped.
- Pylint was not run because upstream CI does not run it for this repository. `.gitlab-ci.yml` only includes `r4.3/gitlab-base.yml` and `r4.3/gitlab-host.yml` from QubesOS/qubes-continuous-integration, whose jobs are source preparation, the host-fc41 RPM build, install and reproducibility checks. pylint is also not installed in `/srv/qubes-lab/.venv`.
- Git identity: `user.name`/`user.email` were unset. They were set locally to `Ubuntu <ubuntu@the AWS lab host>`, the author of the existing branch commit.
- Not changed and not verified here: no live first boot was run (the review's Recipe 1 needs a throwaway VM). Systems that are already installed are not repaired. While sys-usb is unticked and the keyboard box stays ticked (greyed out), `allow_usb_keyboard` stays True and the usb-keyboard pillar is still enabled, exactly as on upstream; that is the review's new issue 9, left for upstream. The text-mode screen is untouched.
- The `PytestDeprecationWarning` in the logs comes from the pytest-asyncio plugin installed in the shared venv, not from these tests.
- Scratch worktrees under `scratch/` were removed; the scratch check scripts and the commit message are kept in `scratch-checks/`.

IMPROVE_COMPLETE
