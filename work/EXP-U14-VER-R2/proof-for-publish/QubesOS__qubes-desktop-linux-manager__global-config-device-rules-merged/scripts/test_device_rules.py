# Defensive regression test for EXP-U14-01:
# Global Config -> Device Attachments assignment_id & AssignmentWrapper policy handling.
from qubesadmin.device_protocol import (
    AssignmentMode,
    DeviceAssignment,
    Port,
    VirtualDevice,
)
from qubesadmin.tests.mock_app import MockDevice
from qubes_config.global_config.device_attachments import (
    AssignmentWrapper,
    AttachmentDescriptionRow,
    AttachmentHandler,
    AutoDeviceDialog,
    DevAttachmentHandler,
    DeviceManager,
)


def test_mixed_auto_and_ask_assignments_not_merged_or_upgraded(
    real_builder, test_qapp_devices
):
    for dev in test_qapp_devices._devices:
        if dev.device_id == "1:2:u011010":
            dev.assigned = [
                ("test-vm", "auto-attach", None),
                ("test-red", "ask-to-attach", None),
            ]
            break
    test_qapp_devices.update_vm_calls()

    manager = DeviceManager(test_qapp_devices)
    manager.load_data()
    handler = AttachmentHandler(
        qapp=test_qapp_devices,
        builder=real_builder,
        device_policy_manager=manager,
        classes=["block", "mic", "usb"],
        assignment_filter=DevAttachmentHandler._filter_auto,
        edit_dialog_class=AutoDeviceDialog,
        prefix="devices_auto",
    )
    hammer_rows = [
        r
        for r in handler.rule_list.get_children()
        if "Hammer" in r.dev_label.get_text()
    ]
    assert len(hammer_rows) == 2
    modes = {
        r.assignment_wrapper.mode: [vm.name for vm in r.assignment_wrapper.frontends]
        for r in hammer_rows
    }
    assert modes == {
        AssignmentMode.AUTO: ["test-vm"],
        AssignmentMode.ASK: ["test-red"],
    }


def test_port_wildcard_distinct_backends_not_merged(test_qapp_devices):
    port_usb = Port(test_qapp_devices.domains["sys-usb"], "2-23", "usb")
    port_net = Port(test_qapp_devices.domains["sys-net"], "2-23", "usb")
    ass1 = DeviceAssignment(
        VirtualDevice(port_usb, device_id="*"),
        frontend_domain=test_qapp_devices.domains["test-vm"],
        mode="ask-to-attach",
    )
    ass2 = DeviceAssignment(
        VirtualDevice(port_net, device_id="*"),
        frontend_domain=test_qapp_devices.domains["test-red"],
        mode="ask-to-attach",
    )
    assert AttachmentHandler.assignment_id(ass1) != AttachmentHandler.assignment_id(ass2)


def test_unchecking_read_only_clears_option(test_qapp_devices):
    backend_vm = test_qapp_devices.domains["sys-usb"]
    frontend_vm = test_qapp_devices.domains["test-vm"]
    dev = next(d for d in backend_vm.devices["block"].get_exposed_devices())
    existing = DeviceAssignment(
        dev,
        frontend_domain=frontend_vm,
        mode="auto-attach",
        options={"read-only": "True"},
    )
    aw = AssignmentWrapper.new_from_existing([existing])
    assert aw.read_only is True

    aw.read_only = False
    aw.changed = True

    unassign_call = (
        frontend_vm.name,
        "admin.vm.device.block.Unassign",
        f"{backend_vm.name}+{dev.port_id}+{dev.device_id.replace(':', '+')}",
        None,
    )
    assign_call = (
        frontend_vm.name,
        "admin.vm.device.block.Assign",
        f"{backend_vm.name}+{dev.port_id}+{dev.device_id.replace(':', '+')}",
        f"device_id='{dev.device_id}' port_id='{dev.port_id}' devclass='block' "
        f"backend_domain='{backend_vm.name}' mode='auto-attach' "
        f"frontend_domain='{frontend_vm.name}'".encode(),
    )
    test_qapp_devices.expected_calls[unassign_call] = b"0\x00"
    test_qapp_devices.expected_calls[assign_call] = b"0\x00"
    aw.save()
    assert assign_call in test_qapp_devices.actual_calls


def test_adminvm_non_editable_row_blocked_on_double_click(
    real_builder, test_qapp_devices
):
    backend_vm = test_qapp_devices.domains["sys-usb"]
    frontend_vm = test_qapp_devices.domains["dom0"]
    dev = next(d for d in backend_vm.devices["block"].get_exposed_devices())
    existing = DeviceAssignment(
        dev,
        frontend_domain=frontend_vm,
        mode="auto-attach",
    )
    aw = AssignmentWrapper.new_from_existing([existing])
    row = AttachmentDescriptionRow(aw, test_qapp_devices)
    assert row.valid is False

    manager = DeviceManager(test_qapp_devices)
    manager.load_data()
    handler = AttachmentHandler(
        qapp=test_qapp_devices,
        builder=real_builder,
        device_policy_manager=manager,
        classes=["block"],
        assignment_filter=DevAttachmentHandler._filter_auto,
        edit_dialog_class=AutoDeviceDialog,
        prefix="devices_auto",
    )
    handler.rule_list.add(row)
    handler.rule_list.select_row(row)
    assert not handler.edit_button.get_sensitive()
    # Double-clicking (row-activated -> edit_rule) must respect row.valid=False
    handler.edit_rule()
    assert handler.edit_dialog.current_row is None


def test_duplicate_device_id_across_ports_both_selectable_in_combo(
    real_builder, test_qapp_devices
):
    test_qapp_devices._devices.append(
        MockDevice(
            test_qapp_devices,
            dev_class="usb",
            device_id="9999:0001::u080650",
            backend_vm="sys-usb",
            port="3-1",
            product="Twin Key",
            vendor="ACME",
        )
    )
    test_qapp_devices._devices.append(
        MockDevice(
            test_qapp_devices,
            dev_class="usb",
            device_id="9999:0001::u080650",
            backend_vm="sys-usb",
            port="3-2",
            product="Twin Key",
            vendor="ACME",
        )
    )
    test_qapp_devices.update_vm_calls()

    manager = DeviceManager(test_qapp_devices)
    manager.load_data()
    dialog = AutoDeviceDialog(
        real_builder,
        test_qapp_devices,
        real_builder.get_object("main_window"),
        manager,
    )
    ports = {
        val[1].port_id
        for val in dialog.dev_modeler._values.values()
        if val[1] is not None and val[1].device_id == "9999:0001::u080650"
    }
    assert ports == {"sys-usb:3-1", "sys-usb:3-2"}
