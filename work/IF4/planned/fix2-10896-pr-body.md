In Qubes Global Config -> Device Assignments, unplugging two previously assigned USB devices makes their device-identity rules show identical `(sys-usb) ?******: unknown vendor unknown usb device` labels and triggers a false `Duplicate rules` error whenever another rule is added or edited.

`AttachmentDescriptionRow.validate()` checked for duplicates by comparing rendered `device_description()` strings, while `AssignmentWrapper.new_from_existing()` left `UnknownDevice` labels without their saved `device_id` (or blank when `assignments[0].device` raised `ProtocolError`). Opening Edit on an unplugged `port="*"` rule also checked `is_device_id_set` (which is `True` when `device_id` is explicit) instead of `isinstance(dev, UnknownDevice)`.

Rules are now compared by `(backend_domain, devclass, port_id, device_id)`, `UnknownDevice` labels prepend the saved `device_id` with Pango markup escaping, and the Edit dialogs check `UnknownDevice` directly. The commit cherry-picks cleanly onto `release4.3` (`v4.3.26`).

| Check (2 unplugged `port="*"` USB rules `1209:0001:SN1001:u030101` & `1209:0002:SN1002:u030101` on `work`, 3rd USB device `1209:0003:SN1003:u030101` plugged in) | Stock `4.3.26-1.fc41` | Patched `4.3.26-1.1.fc41` |
|---|---|---|
| Unplugged rule labels in Device Assignments | Both render as `(sys-usb) ?******: unknown vendor unknown usb device` | `(sys-usb) 1209:0001:SN1001:u030101 (?******...)` and `(sys-usb) 1209:0002:SN1002:u030101 (?******...)` |
| Adding 3rd rule (`1209:0003:SN1003:u030101` -> `work`) | `error_rows=2`, modal `Duplicate rules` dialog | `error_rows=0`, `modal_dialogs=0`, all 3 rules saved to `qubesd` |
| Edit dialog on unplugged `port="*"` rule | `unknown_box` hidden, empty combo left sensitive | `unknown_box` visible, device combo insensitive |
| Adding an actual duplicate rule (`1209:0003:SN1003:u030101` -> `work` twice) | Flagged as `Duplicate rules` | Still flagged as `Duplicate rules` |

Key lines from the live dom0 run:

```text
# Before (qubes-desktop-linux-manager-4.3.26-1.fc41.noarch):
AFTER_ADD_ROWS (3), error_rows=2, modal_dialogs=1:
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
  MODAL_DIALOG title='Duplicate rules'

# After (qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch):
AFTER_ADD_ROWS (3), error_rows=0, modal_dialogs=0:
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
SAVED_TO_QUBESD=OK
=== ASSIGNMENTS AFTER GUI ===
[('*', '1209:0001:SN1001:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0002:SN1002:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0003:SN1003:u030101', 'AssignmentMode.AUTO')]
```

Before (`4.3.26-1.fc41`, false `Duplicate rules` error on adding a third distinct rule):

![Before: false Duplicate rules dialog in Global Config Device Assignments](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/before-duplicate-rules-error.png)

After (`4.3.26-1.1.fc41`, unplugged rules show saved `device_id` and third distinct rule saves cleanly):

![After: unplugged rules show saved device_id and third rule saves without error](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/after-three-rules-saved.png)

Tested on Qubes OS 4.3.2 (Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, nested lab with KSM on at L0) by installing `qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch.rpm` (built with this commit cherry-picked onto `v4.3.26`, since `main` requires `python3-qubesadmin >= 4.4.3`), plus `pytest` (37 passed in `test_device_attachments.py`; the 2 new tests fail on `main`), `black -l88 --check`, `pylint` (`10.00/10`), and `mypy` on `main`. Not tested with physical USB mass-storage drives (`dummy_hcd` USB HID gadgets in `sys-usb` were used; `qubes-global-config` reads the same `admin.vm.device.usb.Assigned` and `Available` records in both cases). Raw logs and screenshots: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/53a848b305ba2ba2265462cc5f2451696ab98708/proofs/QubesOS__qubes-desktop-linux-manager__missing-device-assignment-rules-10896/README.md).

<details><summary>Before: stock qubes-desktop-linux-manager-4.3.26-1.fc41.noarch on dom0 :0</summary>

```text
=== HOST / DOM0 IDENTITY & VERSIONS ===
2026-12-13T00:35:37Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
=== CURRENT EXPOSED USB DEVICES (g0 & g1 unplugged, g2 & g3 plugged in) ===
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
=== CURRENT SAVED ASSIGNMENTS ON work ===
  'sys-usb:*:1209:0001:SN1001:u030101' port_id= * device_id= 1209:0001:SN1001:u030101 mode= AssignmentMode.AUTO
  'sys-usb:*:1209:0002:SN1002:u030101' port_id= * device_id= 1209:0002:SN1002:u030101 mode= AssignmentMode.AUTO

INITIAL_ROWS (2):
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=2, modal_dialogs=1:
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
  MODAL_DIALOG title='Duplicate rules'
INITIAL_ROWS (2):
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=2, modal_dialogs=1:
  row[0]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[1]: text='(sys-usb) ?******: unknown vendor unknown usb device ' error_row=True
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
  MODAL_DIALOG title='Duplicate rules'
=== ASSIGNMENTS AFTER GUI ===
[('*', '1209:0001:SN1001:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0002:SN1002:u030101', 'AssignmentMode.AUTO')]
```
</details>

<details><summary>After: patched qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch RPM on dom0 :0</summary>

```text
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-desktop-linux-manager-4.3.26-1.1########################################
Cleaning up / removing...
qubes-desktop-linux-manager-4.3.26-1.f########################################
qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch

=== HOST / DOM0 IDENTITY & VERSIONS ===
2026-12-13T00:35:59Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
=== CURRENT EXPOSED USB DEVICES (g0 & g1 unplugged, g2 & g3 plugged in) ===
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
=== CURRENT SAVED ASSIGNMENTS ON work ===
  'sys-usb:*:1209:0001:SN1001:u030101' port_id= * device_id= 1209:0001:SN1001:u030101 mode= AssignmentMode.AUTO
  'sys-usb:*:1209:0002:SN1002:u030101' port_id= * device_id= 1209:0002:SN1002:u030101 mode= AssignmentMode.AUTO

INITIAL_ROWS (2):
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=0, modal_dialogs=0:
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
SAVED_TO_QUBESD=OK
INITIAL_ROWS (2):
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
SELECTING_THIRD_DEVICE_ID='1209:0003:SN1003:u030101'
AFTER_ADD_ROWS (3), error_rows=0, modal_dialogs=0:
  row[0]: text='(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[1]: text='(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) ' error_row=False
  row[2]: text='(sys-usb) Keyboard: Generic pid.codes Test PID ' error_row=False
SAVED_TO_QUBESD=OK
=== ASSIGNMENTS AFTER GUI ===
[('*', '1209:0001:SN1001:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0002:SN1002:u030101', 'AssignmentMode.AUTO'), ('*', '1209:0003:SN1003:u030101', 'AssignmentMode.AUTO')]
```
</details>

<details><summary>Regression check: Edit dialog on unplugged rule, true duplicate detection, and qui-devices</summary>

```text
=== LIVE REGRESSION CHECK (#10896) ===
2026-12-13T00:37:37Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
qubes-desktop-linux-manager-4.3.26-1.1.fc41.noarch
LOADED_SAVED_ROWS: 3
  saved_row[0]: '(sys-usb) 1209:0001:SN1001:u030101 (?******: unknown vendor unknown usb device) '
  saved_row[1]: '(sys-usb) 1209:0002:SN1002:u030101 (?******: unknown vendor unknown usb device) '
  saved_row[2]: '(sys-usb) Keyboard: Generic pid.codes Test PID '
EDIT_UNPLUGGED_UNKNOWN_BOX_VISIBLE: True COMBO_SENSITIVE: False
TRUE_DUPLICATE_SHOW_ERROR_CALLED: True Duplicate rules
Warning: The unit file, source configuration file or drop-ins of qubes-widget@qui-devices.service changed on disk. Run 'systemctl --user daemon-reload' to reload units.
active
CLEANED_WORK_ASSIGNMENTS=OK
```
</details>

<details><summary>Unit tests and linters on main (black, pylint, mypy, pytest)</summary>

```text
reformatted qubes_config/tests/test_device_attachments.py

All done! ✨ 🍰 ✨
1 file reformatted, 1 file left unchanged.
All done! ✨ 🍰 ✨
2 files would be left unchanged.
pylint: Command line or configuration file:1: UserWarning: 'Exception' is not a proper value for the 'overgeneral-exceptions' option. Use fully qualified name (maybe 'builtins.Exception' ?) instead. This will cease to be checked at runtime when the configuration upgrader is released.
pylint: Command line or configuration file:1: UserWarning: 'EnvironmentError' is not a proper value for the 'overgeneral-exceptions' option. Use fully qualified name (maybe 'builtins.EnvironmentError' ?) instead. This will cease to be checked at runtime when the configuration upgrader is released.


Report
======
1247 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |2      |NC         |NC         |50.00       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |8      |NC         |NC         |75.00       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |54     |NC         |NC         |92.59       |1.85     |
+---------+-------+-----------+-----------+------------+---------+
|function |39     |NC         |NC         |2.56        |15.38    |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    gi (qubes_config.global_config.device_attachments,qubes_config.tests.test_device_attachments)
      \-repository (qubes_config.global_config.device_attachments,qubes_config.tests.test_device_attachments)
    pytest (qubes_config.tests.test_device_attachments)
    qubes_config 
      \-global_config 
      | \-device_attachments (qubes_config.tests.test_device_attachments)
      \-widgets 
        \-gtk_utils (qubes_config.global_config.device_attachments)
        \-gtk_widgets (qubes_config.global_config.device_attachments)
    qubesadmin (qubes_config.global_config.device_attachments)
      \-device_protocol (qubes_config.global_config.device_attachments)
      \-exc (qubes_config.global_config.device_attachments)
      \-tests 
      | \-mock_app (qubes_config.tests.test_device_attachments)
      \-vm (qubes_config.global_config.device_attachments)



2578 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |1734   |67.26 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |286    |11.09 |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |100    |3.88  |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |458    |17.77 |NC       |NC         |
+----------+-------+------+---------+-----------+



Duplication
-----------

+-------------------------+------+---------+-----------+
|                         |now   |previous |difference |
+=========================+======+=========+===========+
|nb duplicated lines      |0     |NC       |NC         |
+-------------------------+------+---------+-----------+
|percent duplicated lines |0.000 |NC       |NC         |
+-------------------------+------+---------+-----------+



Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10

Success: no issues found in 1 source file
/usr/lib/python3.13/site-packages/pytest_asyncio/plugin.py:208: PytestDeprecationWarning: The configuration option "asyncio_default_fixture_loop_scope" is unset.
The event loop scope for asynchronous fixtures will default to the fixture caching scope. Future versions of pytest-asyncio will default the loop scope for asynchronous fixtures to function scope. Set the default fixture loop scope explicitly in order to avoid unexpected behavior in the future. Valid fixture loop scopes are: "function", "class", "module", "package", "session"

  warnings.warn(PytestDeprecationWarning(_DEFAULT_FIXTURE_LOOP_SCOPE_UNSET))
.....................................s                                   [100%]
=============================== warnings summary ===============================
qubes_config/tests/test_device_attachments.py: 35 warnings
  /work/qubes-desktop-linux-manager/qubes_config/global_config/global_config.py:343: Warning: ../gobject/gsignal.c:1644: signal "rules-changed" already exists in the 'GtkListBox' class ancestry
    GObject.signal_new(

qubes_config/tests/test_device_attachments.py::test_auto_attach_edit_dialog
  /work/qubes-desktop-linux-manager/qubes_config/widgets/gtk_utils.py:346: DeprecationWarning: Gdk.Screen.get_width is deprecated
    if window.get_allocated_width() > window.get_screen().get_width():

qubes_config/tests/test_device_attachments.py::test_auto_attach_edit_dialog
  /work/qubes-desktop-linux-manager/qubes_config/widgets/gtk_utils.py:351: DeprecationWarning: Gdk.Screen.get_height is deprecated
    if window.get_allocated_height() > window.get_screen().get_height() * 0.9:

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
37 passed, 1 skipped, 37 warnings in 6.76s
Building target platforms: noarch
Building for target noarch
```
</details>

Fixes QubesOS/qubes-issues#10896

Written with AI assistance.
