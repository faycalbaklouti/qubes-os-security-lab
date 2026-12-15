# Defensive regression test for EXP-U14-03 (qubes-issues#10754, #10181):
# qui-devices domain-add / domain-delete lifecycle, update_internal_feature boolean,
# Device.__eq__ port identity, and qubes-device-agent @dispvm: target preservation.
from qui.devices import backend, device_widget
from qui.tools.qubes_device_agent import VMAndPortListModeler
from qubesadmin.tests.mock_app import MockDevice, MockDispatcher, MockQube, MockQubes


def _make_tray(monkeypatch):
    monkeypatch.setattr(device_widget.DevicesTray, "register", lambda self: True)
    qapp = MockQubes()
    qapp._qubes["default-dvm"] = MockQube(
        name="default-dvm", qapp=qapp, template_for_dispvms="True"
    )
    qapp._qubes["disp1234"] = MockQube(
        name="disp1234",
        qapp=qapp,
        klass="DispVM",
        running=True,
        features={"internal": "1"},
    )
    for mock_vm in qapp._qubes.values():
        for feature in (
            backend.FEATURE_HIDE_CHILDREN,
            backend.FEATURE_ATTACH_WITH_MIC,
        ):
            mock_vm.features.setdefault(feature, None)
    qapp.update_vm_calls()
    qapp.expected_calls[("dom0", "admin.deviceclass.List", None, None)] = (
        b"0\x00block\nmic\nusb\n"
    )
    dispatcher = MockDispatcher(qapp)
    tray = device_widget.DevicesTray(
        "org.qubes.qui.tray.Devices.test", qapp, dispatcher
    )
    tray.widget_icon.set_visible(False)
    return qapp, dispatcher, tray


def test_cloned_and_deleted_dispvm_template_tracked_in_qui_devices(monkeypatch):
    qapp, dispatcher, tray = _make_tray(monkeypatch)
    assert "default-dvm" in {vm.name for vm in tray.dispvm_templates}

    qapp._qubes["cloned-dvm"] = MockQube(
        name="cloned-dvm",
        qapp=qapp,
        template_for_dispvms="True",
        features={
            backend.FEATURE_HIDE_CHILDREN: None,
            backend.FEATURE_ATTACH_WITH_MIC: None,
        },
    )
    qapp.update_vm_calls()
    dispatcher.handle("", "domain-add", vm="cloned-dvm")
    assert "cloned-dvm" in {vm.name for vm in tray.dispvm_templates}

    # An aborted deletion (domain-pre-delete without domain-delete) must not
    # evict a still-existing disposable template.
    dispatcher.handle("", "domain-pre-delete", vm="cloned-dvm")
    assert "cloned-dvm" in {vm.name for vm in tray.dispvm_templates}

    del qapp._qubes["cloned-dvm"]
    qapp.update_vm_calls()
    dispatcher.handle("", "domain-delete", vm="cloned-dvm")
    assert "cloned-dvm" not in {vm.name for vm in tray.dispvm_templates}


def test_preloaded_disposable_internal_feature_lifecycle(monkeypatch):
    qapp, dispatcher, tray = _make_tray(monkeypatch)
    assert "disp1234" not in {vm.name for vm in tray.vms}

    del qapp._qubes["disp1234"].features["internal"]
    qapp.update_vm_calls()
    dispatcher.handle(
        "disp1234",
        "domain-feature-delete:internal",
        feature="internal",
        oldvalue="1",
    )
    assert "disp1234" in {vm.name for vm in tray.vms}

    qapp._qubes["default-dvm"].features["internal"] = "1"
    qapp.update_vm_calls()
    dispatcher.handle(
        "default-dvm",
        "domain-feature-set:internal",
        feature="internal",
        value="1",
        oldvalue="",
    )
    assert "default-dvm" not in {vm.name for vm in tray.dispvm_templates}


def test_distinct_devices_with_identical_description_do_not_compare_equal(monkeypatch):
    qapp, _dispatcher, tray = _make_tray(monkeypatch)
    qapp._qubes["sys-usb"] = MockQube(name="sys-usb", qapp=qapp, running=True)
    qapp._devices.append(
        MockDevice(
            qapp,
            dev_class="usb",
            device_id="1234:5678::u080650",
            backend_vm="sys-usb",
            port="1-1",
            product="Identical Stick",
            vendor="USBVendor",
        )
    )
    qapp._devices.append(
        MockDevice(
            qapp,
            dev_class="usb",
            device_id="1234:5678::u080650",
            backend_vm="sys-usb",
            port="1-2",
            product="Identical Stick",
            vendor="USBVendor",
        )
    )
    qapp.update_vm_calls()
    exposed = list(qapp.domains["sys-usb"].devices["usb"].get_exposed_devices())
    d1 = backend.Device(exposed[0], tray)
    d2 = backend.Device(exposed[1], tray)
    assert d1.id_string != d2.id_string
    assert d1 != d2


def test_device_agent_preserves_dispvm_prefix_in_api_name():
    modeler = VMAndPortListModeler(
        options={"@dispvm:default-dvm": "", "work": ""},
        domains_info={
            "@dispvm:default-dvm": {"icon": "dispvm-red"},
            "work": {"icon": "appvm-green"},
        },
    )
    api_names = {entry["api_name"] for entry in modeler._entries.values()}
    assert "@dispvm:default-dvm" in api_names
    assert "work" in api_names
