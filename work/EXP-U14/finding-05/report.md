# EXP-U14-05: `qubes-manager` Qube Settings raises unhandled `re.PatternError` on bracketed device/app search terms and `QubesFeatureNotFoundError` when saving `prohibit-start` with an empty rationale

Typing a bracket or parenthesis such as `[AMD/ATI]` or `(rev` into the Devices or Applications search box in `qubes-manager` Qube Settings passes the unescaped word directly to `re.search()`, raising an unhandled `re.PatternError` in the Qt slot. In the Advanced tab of the same dialog, checking "Prohibit start" while leaving the rationale field blank on a qube that did not previously have `prohibit-start` set executes `del self.vm.features["prohibit-start"]` without a `try` block or membership check, raising an unhandled `QubesFeatureNotFoundError` and aborting saves of later settings and tabs.

## Affected Component & Versions

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-manager` |
| `main` SHA | `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` |
| `release4.3` SHA | `15f8d8e193098c703ccc703bbf59cc2861ac139f` (`v4.3.25-1`) |
| Shipped R4.3.2 package | `qubes-manager-4.3.25-1.fc41.noarch` (`logs/dom0-r4.3.2-packages.txt`) |
| Upstream disposition | `tracker-only (code analysis, no user report)` |

## Root Cause

1. `VMSettingsWindow.filter_devices()` (`qubesmanager/settings.py:1732-1740, 1757-1765`) and `filter_apps()` (`:1799-1818`) split the search box text on spaces and call `re.search(word, ..., re.IGNORECASE)` without `re.escape(word)`. Standard `lspci` descriptions (`Radeon [AMD/ATI]`, `(rev c6)`) and `.desktop` names (`(Default)`) routinely contain `[` and `(`, so typing `[` or `(` raises unhandled `re.PatternError: unterminated character set` / `missing ), unterminated subpattern`.
2. `VMSettingsWindow.__apply_advanced_tab__()` (`qubesmanager/settings.py:1350-1359`):
   - When `prohibit-start` is initially unset (`rationale == ""`) and the user checks `prohibit_start_checkbox` (`isChecked() == True`) without typing a rationale (`prohibit_start_rationale.text() == ""`), line 1351 enters the `if` branch (`True != False`), line 1355 evaluates `bool("") and True` (`False`), and line 1358 executes `del self.vm.features["prohibit-start"]` outside any `try ... except qubesadmin.exc.QubesException` block.
   - `qubesadmin` calls `admin.vm.feature.Remove` for `"prohibit-start"`, which raises `QubesFeatureNotFoundError` and aborts `save_changes()` before `gui-allow-fullscreen`, `gui-allow-utf8-titles`, Firewall, Devices, Applications, or Services changes are saved.

## Threat-Model Placement

Dom0 Qube Settings UI crash/abort reliability defects. While `.desktop` application names originate from template/AppVM `qvm-sync-appmenus` metadata and PCI strings from hardware descriptors, triggering `re.PatternError` requires the dom0 user typing regex metacharacters into the search bar. Non-QSB (`LOW`, `tracker-only` per the `qubes-devel` steer).

## Verification

Reproduced in the Fedora `expu14-ci` PyQt6/Xvfb test container against `qubes-manager` `main` (`55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b`):

- Reproducer: `finding-05/poc/test_exp_u14_05_settings_regex_and_prohibit_start.py`
- Pre-fix output (`finding-05/poc/pre-fix.log`): 2 failed (`rc=1`, `re.PatternError: unterminated character set at position 0` and unexpected `admin.vm.feature.Remove` on unset `prohibit-start`)
- Post-fix output (`finding-05/poc/post-fix.log`): 2 passed (`rc=0`), and full `qubesmanager/tests/test_vm_settings.py` suite passes (`295 passed` in `logs/qm-vm-settings-suite-post.log`)
- Patch: `finding-05/patch/0001-settings-escape-device-app-search-terms-and-guard-un.patch` (`git apply --check` clean on both `main` and `origin/release4.3`)
