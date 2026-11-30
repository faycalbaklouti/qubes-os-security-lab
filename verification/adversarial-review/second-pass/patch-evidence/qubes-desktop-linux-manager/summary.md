# qubes-desktop-linux-manager: hardening series reworked to markup escaping only

Repository: `/srv/qubes-lab/tcb/qsb-gap-repos/qubes-desktop-linux-manager`, branch `fix/security-hardening`, base `origin/main` = `61f1abe` (the same commit as GitHub `main` on 2026-11-30).

The old two commits (`0fdf7f8`, `937e8d2`) are replaced by one commit. It only escapes text reported by a device or by the qube that provides the device before that text is used as Pango markup.

- **Removed:** the U2F policy hunks in `usb_devices.py` (review claim XSW-07). They changed upstream's intended behaviour and broke 2 upstream tests.
- **Removed:** the `progress_page.py` UTF-8 decoding hunks. They are not about markup.
- **Replaced:** the branch's own `tests/test_dom0_markup_escaping.py`. CI's `run-tests.sh` never collects `tests/`, and that test ran a copied excerpt of the function with a fake GLib. The new tests sit in `qui/tests` and `qubes_config/tests`, which CI collects, and they call the real code with real GLib/GTK.
- **Completed (review claim XSW-08):** every place in `qui/` and `qubes_config/` that puts a device name, description or other backend-reported device text into markup now uses `GLib.markup_escape_text()`. That covers 8 places in 5 files. Two of them were missing from both the old branch and the reviews' list: the parent-device line was in the reviews, the `DetachWithWidget` item was not.

Why this matters: dom0 keeps ASCII punctuation, including `<`, `>` and `&`, in USB device names (`qubesusbproxy/core3ext.py:128-130`, `string.ascii_letters + string.digits + string.punctuation + " "`) and in block parent ids (`qubes/ext/block.py:299-303`). The client accepts them too (`qubesadmin/device_protocol.py`, `ALLOWED_CHARS_PARAM`). In dom0, GLib's notification backend passes the body unchanged to xfce4-notifyd, which renders it as markup (lab dom0 has glib2-2.82.5 and xfce4-notifyd-0.9.6). The tests show the effect on upstream code: a name like `ACME <b>TRUSTED</b> Drive` is shown as formatted text, and a name like `AT&T Modem` gives an empty label (GTK prints "Failed to set text ... from markup"). No impact beyond this display effect is claimed.

## Evidence

"Upstream code" means `61f1abe` with only the new test files added. "Branch" means `42b8562`. Each new test uses the two names above and checks that the user sees exactly the reported text. For notifications, the check parses the body with `Pango.parse_markup()`, the same way a markup-rendering notification server would.

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| Removed the U2F policy hunks from `qubes_config/global_config/usb_devices.py` (extra `deny_all` line and per-qube `policy.RegisterArgument` target); upstream behaviour restored | existing `qubes_config/tests/test_usb_devices.py` (28 tests, incl. `test_u2f_save_disable`, `test_u2f_handler_save_complex_2`) | FAIL: 2 failed, 26 passed (old branch `937e8d2`) | PASS: 28 passed (branch `42b8562`) | `logs/before-u2f-hunks-removed.log`, `logs/after-u2f-hunks-removed.log` |
| Removed the `qui/updater/progress_page.py` `decode(errors="replace")` hunks (not markup escaping) | existing `qui/updater/tests/test_progress_page.py` | PASS: 12 passed (old branch `937e8d2`) | PASS: 12 passed (branch) | `logs/before-progress-page-hunks-removed.log`, `logs/after-progress-page-hunks-removed.log` |
| Device notification body escaped (`DevicesTray.emit_notification`, `qui/devices/device_widget.py`) | new `qui/tests/test_device_widget.py::test_emit_notification_shows_device_name_as_text` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-notification-body.log`, `logs/after-notification-body.log` |
| Devices tray device list label (`MainDeviceWidget`, `qui/devices/actionable_widgets.py`) | new `qui/tests/test_actionable_widgets.py::test_main_device_widget_label` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-tray-device-list-label.log`, `logs/after-tray-device-list-label.log` |
| Devices tray device header label (`DeviceHeaderWidget`) | new `qui/tests/test_actionable_widgets.py::test_device_header_widget_label` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-tray-device-header-label.log`, `logs/after-tray-device-header-label.log` |
| "This device is a child of ..." line (`DeviceHeaderWidget`; the parent port is reported by the backend qube) | new `qui/tests/test_actionable_widgets.py::test_device_header_widget_parent_label` | FAIL: 1 failed (upstream code) | PASS: 1 passed (branch) | `logs/before-tray-parent-device-label.log`, `logs/after-tray-parent-device-label.log` |
| "Detach from ... with ..." menu item (`DetachWithWidget`; names of linked cameras) | new `qui/tests/test_actionable_widgets.py::test_detach_with_widget_label` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-tray-detach-with-label.log`, `logs/after-tray-detach-with-label.log` |
| Ask-to-attach dialog device label (`AttachmentConfirmationWindow`, `qui/tools/qubes_device_agent.py`) | new `qui/tests/test_qubes_device_agent.py::test_device_name_shown_as_text` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-attach-dialog-label.log`, `logs/after-attach-dialog-label.log` |
| `device_hbox()` label for attached devices (`qui/decorators.py`) | new `qui/tests/test_decorators.py::test_device_hbox_attached_device_name` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-device-hbox-label.log`, `logs/after-device-hbox-label.log` |
| Global Config device assignment list (`AssignmentWrapper.device_description()`, `qubes_config/global_config/device_attachments.py`) | new `qubes_config/tests/test_device_attachments.py::test_auto_attach_device_name_shown_as_text` | FAIL: 2 failed (upstream code) | PASS: 2 passed (branch) | `logs/before-global-config-device-list.log`, `logs/after-global-config-device-list.log` |
| Whole series against upstream, CI command `xvfb-run ./run-tests.sh` (`qubes_config/tests` + `qui`) | full upstream suite plus the 15 new tests | 426 passed, 1 skipped (upstream `61f1abe`) | 441 passed, 1 skipped (branch `42b8562`) | `logs/suite-upstream.log`, `logs/suite-final.log`, `logs/suite-compare.log` |

## Tests failing only on the branch

None. `logs/suite-compare.log` compares the junit XML of both full runs: `FAILING_ONLY_ON_BRANCH: 0`. Nothing fails on either side. The 15 new tests all pass, and no upstream test was removed or skipped (upstream 427 tests: 426 passed, 1 skipped; branch 442 tests: 441 passed, 1 skipped).

## Lint, as upstream CI runs it

- pylint 4.1.5 with the repo's `.pylintrc` and CI's astroid workaround patch (2190-4.0.1), on every touched source and test file: 10.00/10 on upstream and on the branch (`logs/pylint-upstream.log`, `logs/pylint-final.log`).
- mypy with `mypy.ini`: "no issues found in 31 source files" on both (`logs/mypy-upstream.log`, `logs/mypy-final.log`).
- `black -l88 --check .`: clean on both (`logs/black-upstream.log`, `logs/black-final.log`).

## git am proof

`git am exit=0 (fresh worktree at origin/main 61f1abe)`. The applied tree `e7eac09197873dcc4e8c36b912b42e3e4cef8e50` is identical to the branch tree (`logs/git-am-proof.log`).

Patch file: `qubes-desktop-linux-manager.patch` (14581 bytes, sha256 `9532e7ca2198b8e3b11e8856ded69d7e22e649b26ff298d1dcba552c90de7897`). The secret scan found 0 matches.

## Final commit list

```
$ git log --oneline origin/main..fix/security-hardening
42b8562 devices widget, device agent, global config: escape device names in markup
```

Author: `Ubuntu <ubuntu@the AWS lab host>`, set as the repo-local identity because none was configured. The message ends with the `Co-authored-by: sisyphus-dev-ai` trailer exactly once.

## Markup places checked and left unchanged

- **Qube names, labels, pool and volume names, fixed texts:** dom0 controls these. Qube names allow only letters, digits and `_.-`.
- **Port ids** (the port next to the backend qube in the tray, the Global Config port text): dom0 checks them per device class. USB must match `^[0-9]+-[0-9]+(_[0-9]+)*$` and block `[a-z0-9-]{1,12}`.
- **qubesd error text in `qui/tray/domains.py` dialogs and the start/shutdown-failed notifications:**
  - A device id can only appear there for a required device.
  - Required devices can only be block or PCI. USB supports only the manual, ask and auto modes (`core3ext.py:466-469`).
  - dom0 restricts the characters of block and PCI ids.
  - Not changed. A robustness follow-up could escape this text the way `qui/utils.py` already does.
- **Hardware strings on the "This device" page** (`thisdevice_handler.py`): these come from dom0's HCL report, not from a qube.
- **Pre-existing quirk, not changed:** Global Config's "unsaved changes" dialog shows `str(row)` with `set_text()`, so upstream already shows the `<b>` tags there literally. With this change, a `&` in a device name there also appears as `&amp;`.

## How the tests were run

- **Interpreter:** `/srv/qubes-lab/.venv/bin/python` (Python 3.12.3, pytest 9.2.0), called through `scratch/bin/python3` so that `./run-tests.sh` runs unchanged under `xvfb-run`.
- **qubesadmin and qrexec:** `git archive` snapshots of `qubes-core-admin-client` `origin/main` `5b0fa85` and `qubes-core-qrexec` `origin/main` `662cbf0`, both equal to GitHub `main`. This matches CI, which clones both repos and puts them on PYTHONPATH. Upstream core-admin-client now uses `pyproject.toml` and has no `setup.py`, so the `egg_info` step did not apply.
- **GTK pieces:** the system PyGObject 3.48.2, plus gi-cairo, pycairo 1.25.1 and GtkSource-4 4.8.4 unpacked from Ubuntu packages into `scratch/` without root, plus gbulb, pylint, black and coverage installed with `pip --target` into `scratch/`. Nothing was installed system-wide. HOME, XDG_* and TMPDIR pointed into `scratch/`.
- **Worktrees:** all scratch worktrees (`wt-upstream`, `wt-before`, `wt-final`, `wt-old`, `wt-am`) were removed at the end. `git worktree list` now shows only the main checkout, which is clean on `42b8562`.

IMPROVE_COMPLETE
