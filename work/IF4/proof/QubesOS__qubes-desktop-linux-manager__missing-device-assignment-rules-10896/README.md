# End-to-end proof: Global Config Device Assignment rules for unplugged devices (`QubesOS/qubes-issues#10896`)

In Qubes OS Global Config -> Device Assignments, unplugging two previously assigned USB devices makes their device-identity (`port_id="*"`) rules render identically as `(sys-usb) ?******: unknown vendor unknown usb device` and triggers a false **Duplicate rules** error whenever another rule is added or edited.

Patch: [`0001-global_config-distinguish-missing-device-assignment-.patch`](0001-global_config-distinguish-missing-device-assignment-.patch) (commit `4218b29d7c80` on `QubesOS/qubes-desktop-linux-manager` `main` `364dc8a94d3d`; live dom0 RPM tested as a clean cherry-pick `6e97cdca6fa4` onto `v4.3.26` `04b471e4e88b` because `main` requires `python3-qubesadmin >= 4.4.3`).

## Environment

- Qubes OS 4.3.2 nested lab (`KSM on at L0`), Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xorg `:0` Xfce session (`1280x800`)
- Packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`
- Stock RPM: `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`
- Patched RPM: `qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch`

## Before / After Summary

| Scenario (2 unplugged USB `port="*"` rules `1209:0001:SN1001:u030101` & `1209:0002:SN1002:u030101` on `work`, 3rd USB device `1209:0003:SN1003:u030101` plugged in) | Stock `4.3.26-1.fc41` | Patched `4.3.26-1.1.fc41` |
|---|---|---|
| Unplugged rule labels in Device Assignment list | Both render identically as `(sys-usb) ?******: unknown vendor unknown usb device` | Each prepends its saved `device_id`: `(sys-usb) 1209:0001:SN1001:u030101 (?******...)` and `(sys-usb) 1209:0002:SN1002:u030101 (?******...)` |
| Adding 3rd distinct device-identity rule (`1209:0003:SN1003:u030101` -> `work`) | `error_rows=2`, modal **`Duplicate rules`** error dialog pops up (`before-duplicate-rules-error.png`) | `error_rows=0`, `modal_dialogs=0`, all 3 assignments saved cleanly to `qubesd` (`after-three-rules-saved.png`) |
| Opening Edit on an unplugged `port="*"` rule | `unknown_box` hidden (`is_device_id_set` is `True` on `UnknownDevice` with explicit `device_id`), empty combo left sensitive | `unknown_box` visible (`True`), device combo insensitive (`False`) (`regression.log`) |
| Adding an actual duplicate rule (`1209:0003:SN1003:u030101`, `port="*"` -> `work` twice) | Flagged as `Duplicate rules` | Still flagged as `Duplicate rules` (`regression.log`); `qui-devices` service active |

## Screenshots (full dom0 `:0` screen)

- Before (`4.3.26-1.fc41`): [`before-duplicate-rules-error.png`](before-duplicate-rules-error.png)
- After (`4.3.26-1.1.fc41`): [`after-three-rules-saved.png`](after-three-rules-saved.png)

## Exact Reproduction & Verification Steps

1. Expose three USB devices with distinct `device_id`s from `sys-usb` (`1209:0001:SN1001:u030101`, `1209:0002:SN1002:SN1002` / `1209:0002:SN1002:u030101`, `1209:0003:SN1003:u030101`), assign the first two to `work` by device identity only (`qvm-usb assign --device work sys-usb:2-1` and `sys-usb:3-1`), and unplug those two devices while leaving the third plugged in (`before-setup.log`, `after-setup.log`).
2. Open `qubes-global-config` on `:0` -> **Device Assignments**, click **Add new rule**, select the plugged-in third device (`1209:0003:SN1003:u030101`), uncheck **Port**, select `work`, and click **OK** (`before-gui.log`, `after-gui.log`).
3. Run unit tests and linters on `main`: `pytest qubes_config/tests/test_device_attachments.py qubes_config/tests/test_screenshots.py` (38 passed; the 2 new tests fail on `main` before the fix), `black -l88 --check`, `pylint --rcfile=.pylintrc` (`10.00/10`), and `mypy` (`Success: no issues found`) (`ci-unit-lint.log`).

## Not Covered

- Physical USB mass-storage drives (emulated Linux `dummy_hcd` USB HID devices in `sys-usb` were used; `qubes-global-config` reads the same `admin.vm.device.usb.Assigned` / `Available` records in both cases).

## Files

- [`before-setup.log`](before-setup.log), [`before-gui.log`](before-gui.log), [`before-duplicate-rules-error.png`](before-duplicate-rules-error.png)
- [`rpm-install.log`](rpm-install.log), [`after-setup.log`](after-setup.log), [`after-gui.log`](after-gui.log), [`after-three-rules-saved.png`](after-three-rules-saved.png)
- [`regression.log`](regression.log), [`ci-unit-lint.log`](ci-unit-lint.log)
- [`0001-global_config-distinguish-missing-device-assignment-.patch`](0001-global_config-distinguish-missing-device-assignment-.patch)
