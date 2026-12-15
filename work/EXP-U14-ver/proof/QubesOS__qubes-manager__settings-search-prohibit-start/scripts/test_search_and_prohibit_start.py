# Defensive regression test for EXP-U14-05:
# VMSettingsWindow unescaped re.search() in filter_devices/filter_apps and
# unhandled QubesFeatureNotFoundError on empty prohibit-start rationale.
from unittest import mock

import qubesmanager.settings as vm_settings
from qubesadmin.tests.mock_app import MockDevice, MockQube


def _make_settings_win(qapp, test_qubes_app):
    test_qubes_app._qubes["test-filter-vm"] = MockQube(
        name="test-filter-vm",
        qapp=test_qubes_app,
        label="green",
        virt_mode="hvm",
        template="fedora-36",
    )
    test_qubes_app._devices.append(
        MockDevice(
            test_qubes_app,
            dev_class="pci",
            device_id="0x1002:0x1638::p030000",
            backend_vm="dom0",
            port="00_08.0",
            product="Radeon [AMD/ATI] Cezanne (rev c6)",
            vendor="AMD",
        )
    )
    test_qubes_app.update_vm_calls()
    vm = test_qubes_app.domains["test-filter-vm"]
    test_qubes_app.expected_calls[(vm.name, "admin.vm.notes.Get", None, None)] = (
        b"0\x00Notes\x00"
    )
    test_qubes_app.expected_calls[
        (vm.name, "admin.vm.feature.Get", "preload-dispvm-max", None)
    ] = b"0\x00"
    test_qubes_app.expected_calls[
        ("dom0", "admin.vm.feature.Get", "preload-dispvm-max", None)
    ] = b"0\x00"

    def fake_appmenus(cmd):
        if cmd[1] == "--get-available":
            return (
                b"amd.desktop|Tool [AMD/ATI] (Default)||\n"
                b"plain.desktop|Plain Editor||\n"
            )
        return b""

    with mock.patch("subprocess.check_output", side_effect=fake_appmenus):
        win = vm_settings.VMSettingsWindow(vm, "devices", qapp, test_qubes_app)
    return vm, win


def test_filter_devices_and_apps_handle_regex_metacharacters(
    qapp, test_qubes_app
):
    _vm, win = _make_settings_win(qapp, test_qubes_app)

    # Typing partial bracketed PCI/app descriptions like '[' or '(rev' or '[AMD/ATI]'
    # must filter literally without raising re.PatternError.
    for query in ("[", "(rev", "[AMD/ATI]"):
        win.dev_search.setText(query)
        win.filter_devices()

    visible_devs = [
        win.dev_list.available_list.item(i).text()
        for i in range(win.dev_list.available_list.count())
        if not win.dev_list.available_list.item(i).isHidden()
    ]
    assert any("[AMD/ATI]" in text for text in visible_devs)

    for query in ("[", "(Default", "[AMD/ATI]"):
        win.app_search.setText(query)
        win.filter_apps()

    visible_apps = [
        win.app_list.available_list.item(i).text()
        for i in range(win.app_list.available_list.count())
        if not win.app_list.available_list.item(i).isHidden()
    ]
    assert visible_apps == ["Tool [AMD/ATI] (Default)"]


def test_prohibit_start_checked_with_empty_rationale_does_not_crash_save(
    qapp, test_qubes_app
):
    vm, win = _make_settings_win(qapp, test_qubes_app)
    assert "prohibit-start" not in vm.features

    # User checks prohibit-start with empty rationale and also changes fullscreen setting
    win.prohibit_start_checkbox.setChecked(True)
    win.prohibit_start_rationale.setText("")
    for idx in range(win.allow_fullscreen.count()):
        if win.allow_fullscreen.itemData(idx) is True:
            win.allow_fullscreen.setCurrentIndex(idx)
            break

    fs_call = (
        vm.name,
        "admin.vm.feature.Set",
        "gui-allow-fullscreen",
        b"1",
    )
    test_qubes_app.expected_calls[fs_call] = b"0\x00"

    errors = win.__apply_advanced_tab__()
    assert errors == []
    assert fs_call in test_qubes_app.actual_calls
