# Defensive regression test for EXP-U14-02:
# Qube Settings -> Devices 'Configure strict reset for PCI devices' port_id
# underscore/colon mismatch, truthy 'False' option serialization, and apply() sync.
from unittest import mock

import qubesmanager.device_list as device_list
import qubesmanager.settings as vm_settings
from qubesadmin.tests.mock_app import MockDevice, MockQube


def _open_pci_settings(qapp, test_qubes_app, assigned_opts):
    test_qubes_app._qubes["test-pci-dev"] = MockQube(
        name="test-pci-dev", qapp=test_qubes_app, label="green", virt_mode="hvm"
    )
    test_qubes_app._devices.append(
        MockDevice(
            test_qubes_app,
            dev_class="pci",
            device_id="0x8008:0x1234::p040000",
            backend_vm="dom0",
            port="00_04.3",
            product="Important PCI Controller",
            vendor="Test",
            assigned=[("test-pci-dev", "required", assigned_opts)],
        )
    )
    test_qubes_app.update_vm_calls()
    vm = test_qubes_app.domains["test-pci-dev"]
    test_qubes_app.expected_calls[(vm.name, "admin.vm.notes.Get", None, None)] = (
        b"0\x00Notes\x00"
    )
    test_qubes_app.expected_calls[
        (vm.name, "admin.vm.feature.Get", "preload-dispvm-max", None)
    ] = b"0\x00"
    test_qubes_app.expected_calls[
        ("dom0", "admin.vm.feature.Get", "preload-dispvm-max", None)
    ] = b"0\x00"
    with mock.patch("subprocess.check_output", return_value=b""):
        win = vm_settings.VMSettingsWindow(vm, "devices", qapp, test_qubes_app)
    return vm, win


def test_existing_no_strict_reset_shown_selected_and_can_be_disabled(
    qapp, test_qubes_app
):
    vm, win = _open_pci_settings(qapp, test_qubes_app, ["no-strict-reset"])

    dlg = device_list.PCIDeviceListWindow(
        vm=vm,
        qapp=qapp,
        dev_list=win.dev_list,
        no_strict_reset_list=win.new_strict_reset_list,
        parent=win,
    )
    # Active no-strict-reset device on port 00_04.3 must appear selected
    assert len(dlg.device_list.selectedItems()) == 1

    # User deselects device to re-enable strict PCI reset
    dlg.device_list.clearSelection()
    dlg.save_and_apply()
    assert win.new_strict_reset_list == []

    unassign_call = (
        "test-pci-dev",
        "admin.vm.device.pci.Unassign",
        "dom0+00_04.3+0x8008+0x1234++p040000",
        None,
    )
    assign_strict_call = (
        "test-pci-dev",
        "admin.vm.device.pci.Assign",
        "dom0+00_04.3+0x8008+0x1234++p040000",
        b"device_id='0x8008:0x1234::p040000' port_id='00_04.3' devclass='pci' "
        b"backend_domain='dom0' mode='required' frontend_domain='test-pci-dev'",
    )
    test_qubes_app.expected_calls[unassign_call] = b"0\x00"
    test_qubes_app.expected_calls[assign_strict_call] = b"0\x00"

    assert win.__apply_devices_tab__() == []
    assert unassign_call in test_qubes_app.actual_calls
    assert assign_strict_call in test_qubes_app.actual_calls


def test_false_string_not_treated_as_no_strict_reset_and_apply_syncs_state(
    qapp, test_qubes_app
):
    vm, win = _open_pci_settings(qapp, test_qubes_app, None)
    assert win.current_strict_reset_list == []

    # Enable no-strict-reset and click Apply (without closing dialog)
    win.new_strict_reset_list = ["00_04.3"]
    unassign_call = (
        "test-pci-dev",
        "admin.vm.device.pci.Unassign",
        "dom0+00_04.3+0x8008+0x1234++p040000",
        None,
    )
    assign_nostrict_call = (
        "test-pci-dev",
        "admin.vm.device.pci.Assign",
        "dom0+00_04.3+0x8008+0x1234++p040000",
        b"device_id='0x8008:0x1234::p040000' port_id='00_04.3' devclass='pci' "
        b"backend_domain='dom0' mode='required' frontend_domain='test-pci-dev' "
        b"_no-strict-reset='True'",
    )
    test_qubes_app.expected_calls[unassign_call] = b"0\x00"
    test_qubes_app.expected_calls[assign_nostrict_call] = b"0\x00"

    with mock.patch("subprocess.check_output", return_value=b""):
        win.apply()
    assert assign_nostrict_call in test_qubes_app.actual_calls
    assert win.current_strict_reset_list == ["00_04.3"]

    # Simulate string 'False' in options: must not be treated as active no-strict-reset
    fake_ass = mock.MagicMock()
    fake_ass.port_id = "00_04.3"
    fake_ass.options = {"no-strict-reset": "False"}
    with mock.patch.object(
        vm.devices["pci"], "get_assigned_devices", return_value=[fake_ass]
    ):
        win.define_strict_reset_devices()
    assert win.current_strict_reset_list == []
