# EXP-U14-04: Global Config `QMemManHelper.save_values()` writes bare dict keys that corrupt `/etc/qubes/qmemman.conf`, resets saved Memory/Dom0-UpdateVM edits in the UI, miscomputes `UpdateProxy.is_changed()` without Whonix, and closes on failed OK save

Saving memory settings in Qubes Global Config -> General when `/etc/qubes/qmemman.conf` has its shipped default commented keys (`#vm-min-mem = 200MiB`, `#dom0-mem-boost = 350MiB`) appends bare dictionary keys (`vm-min-memdom0-mem-boost`) without `= <value>
`, corrupting `/etc/qubes/qmemman.conf` so `ConfigParser` raises `ParsingError`. In addition, `MemoryHandler.save()` and `UpdatesHandler.save()` omit updating their initial values before `GlobalConfig.perform_save()` calls `page.reset()`, `UpdateProxy.is_changed()` hardcodes `self.rules[:-2]` even on systems without Whonix (1 default rule), and `GlobalConfig._ok()` quits and discards edits even when `save_page()` returns `False`.

## Affected Component & Versions

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-desktop-linux-manager` |
| `main` SHA | `364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2` |
| `release4.3` SHA | `abed786495fbef3cb4471bd33cb496847d35233f` (`v4.3.26`) |
| Shipped R4.3.2 package | `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch` (`logs/dom0-r4.3.2-packages.txt`) |
| Upstream disposition | `tracker-only (code analysis, no user report)` |

## Root Cause

1. `QMemManHelper.get_values()` and `save_values()` (`qubes_config/global_config/basics_handler.py:379-420`):
   - Shipped `/etc/qubes/qmemman.conf` (`qubes-core-admin/etc/qmemman.conf`) contains `[global]` with `#vm-min-mem = 200MiB` and `#dom0-mem-boost = 350MiB` commented out.
   - `get_values()` (`:381-385`) checks `has_section("global")` and calls `self.qmemman_config.get("global", key)` without `has_option()`, raising unhandled `configparser.NoOptionError` (`MemoryHandler.__init__` at `:449` only catches `qubesadmin.exc.QubesException`).
   - `save_values()` (`:407-417`) scans existing lines for `line.strip().startswith(key)` (which does not match `#vm-min-mem = ...`), then executes `for line in lines_to_add: config_lines.append(line)` (`:416-417`), iterating over the dictionary's keys instead of `lines_to_add.values()`. That writes `vm-min-memdom0-mem-boost` to `/etc/qubes/qmemman.conf`, causing `configparser.ParsingError` on subsequent reads by `qmemmand` and Global Config.
2. Post-save `page.reset()` state snap-back (`basics_handler.py:472-477`, `updates_handler.py:775-777`):
   - `GlobalConfig.perform_save()` (`global_config.py:668-669`) calls `page.save()` and immediately `page.reset()`. Neither `MemoryHandler.save()` (which leaves `self.initial_values` stale) nor `UpdatesHandler.save()` (which leaves `self.dom0_updatevm_model` initial value stale) updates its baseline on save, so clicking Apply saves to disk/qubesd and immediately snaps the spinbuttons and dom0 UpdateVM combobox back to the pre-save values (and marks them unsaved again if re-saved).
3. `UpdateProxy.is_changed()` (`qubes_config/global_config/updates_handler.py:602-603`):
   - Compares `[rule.raw_rule for rule in self.current_exception_rules] != self.rules[:-2]`, assuming there are always 2 default tail rules (Whonix + TemplateVM). On a system without Whonix (`self.has_whonix == False`), there is only 1 default rule (`@type:TemplateVM`), so whenever at least one exception rule exists, `self.rules[:-2]` drops an exception rule and `is_changed()` permanently returns `True`.
4. `GlobalConfig._ok()` (`qubes_config/global_config/global_config.py:697-704`):
   - `_apply()` discards the boolean return value of `self.save_page(page)`, and `_ok()` unconditionally calls `self._quit(widget)` even when saving failed and displayed an error dialog, closing the application and losing the user's unsaved page state.

## Threat-Model Placement

Dom0 admin-UI configuration corruption (`qmemman.conf` `ParsingError`) and state-loss reliability bugs. No untrusted guest triggers this autonomously; non-QSB (`LOW`, `tracker-only` per the `qubes-devel` steer).

## Verification

Reproduced in the Fedora `expu14-ci` GTK3/Xvfb test container against `qubes-desktop-linux-manager` `main` (`364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2`):

- Reproducer: `finding-04/poc/test_exp_u14_04_global_config_qmemman_updates.py`
- Pre-fix output (`finding-04/poc/pre-fix.log`): 5 failed (`rc=1`)
- Post-fix output (`finding-04/poc/post-fix.log`): 61 passed (`rc=0`, 5 new regression tests + all 56 upstream `test_basics_handler.py`, `test_update_handler.py`, and `test_global_config.py` tests; full repo suite `355 passed` in `logs/dlm-full-suite-post.log`)
- Patch: `finding-04/patch/0001-global_config-fix-qmemman.conf-save-corruption-and-p.patch` (`git apply --check` clean on both `main` and `origin/release4.3`)
