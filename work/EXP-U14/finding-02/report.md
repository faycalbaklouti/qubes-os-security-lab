# EXP-U14-02: Qube Settings PCI strict-reset dialog converts `_` to `:` in `port_id`, hiding active `no-strict-reset` overrides and failing to re-enable strict PCI reset

In `qubes-manager` Qube Settings -> Devices, `VMSettingsWindow.define_strict_reset_devices()` converts underscores to colons in `assignment.port_id` (`"00_04.3"` -> `"00:04.3"`), while `PCIDeviceListWindow` and `__apply_devices_tab__()` compare against raw `dev.port_id` (`"00_04.3"`). As a result, PCI devices already configured with `no-strict-reset=True` appear unselected in "Configure strict reset for PCI devices", and deselecting them to restore strict PCI reset silently skips the reassignment and leaves `no-strict-reset=True` active.

## Affected Component & Versions

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-manager` |
| `main` SHA | `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` |
| `release4.3` SHA | `15f8d8e193098c703ccc703bbf59cc2861ac139f` (`v4.3.25-1`) |
| Shipped R4.3.2 package | `qubes-manager-4.3.25-1.fc41.noarch` (`logs/dom0-r4.3.2-packages.txt`) |
| Upstream disposition | `tracker-only (code analysis, no user report)` |

## Root Cause

1. `VMSettingsWindow.define_strict_reset_devices()` (`qubesmanager/settings.py:1694-1703`) populates `self.current_strict_reset_list` with `assignment.port_id.replace("_", ":")` (for example `"00:04.3"`).
2. `PCIDeviceListWindow.fill_device_list()` (`qubesmanager/device_list.py:51-56`) checks `if port_id in self.no_strict_reset_list:` using `dev.port_id` (`"00_04.3"`), which never matches `"00:04.3"`, so existing `no-strict-reset` PCI devices are shown unselected.
3. In `VMSettingsWindow.__apply_devices_tab__()` (`qubesmanager/settings.py:1650-1660`), `(dev.port_id in self.current_strict_reset_list) != (dev.port_id in self.new_strict_reset_list)` evaluates `("00_04.3" in ["00:04.3"]) != ("00_04.3" in [])` -> `False != False` -> `False`. Attempting to re-enable strict PCI reset makes zero admin API calls and leaves `no-strict-reset=True` active on the HVM/NetVM/USBVM.
4. Even if the `elif` branch were reached when disabling `no-strict-reset`, line 1656 sets `current_assignment.options["no-strict-reset"] = False` instead of deleting the option key. Over the admin wire protocol, option values serialize as strings (`_no-strict-reset='False'`), and `if assignment.options.get("no-strict-reset", False):` at line 1698 evaluates `bool("False") == True`.
5. `VMSettingsWindow.apply()` (`qubesmanager/settings.py:377-392`) re-initializes the Basic and Advanced tabs without syncing `self.current_strict_reset_list = self.new_strict_reset_list.copy()`.

## Threat-Model Placement

Requires a dom0 user managing PCI passthrough strict-reset exemptions in Qube Settings. While failing to re-enable strict PCI reset weakens PCI reset isolation when an admin attempts to harden an existing `no-strict-reset` assignment, no untrusted guest can trigger this without dom0 UI interaction. Marked non-QSB admin-UI fail-open (`LOW`, `tracker-only` per the `qubes-devel` steer).

## Verification

Reproduced in the Fedora `expu14-ci` PyQt6/Xvfb test container against `qubes-manager` `main` (`55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b`):

- Reproducer: `finding-02/poc/test_exp_u14_02_strict_reset_pci.py`
- Pre-fix output (`finding-02/poc/pre-fix.log`): 2 failed (`rc=1`)
- Post-fix output (`finding-02/poc/post-fix.log`): 2 passed (`rc=0`), and full `qubesmanager/tests/test_vm_settings.py` suite passes (`295 passed` in `logs/qm-vm-settings-suite-post.log`)
- Patches: `finding-02/patch/0001-settings-fix-PCI-strict-reset-port_id-format-and-opt.patch` (`main`) and `finding-02/patch/0001-settings-fix-PCI-strict-reset-port_id-format-and-opt-release4.3.patch` (`origin/release4.3`), both `git apply --check` clean
