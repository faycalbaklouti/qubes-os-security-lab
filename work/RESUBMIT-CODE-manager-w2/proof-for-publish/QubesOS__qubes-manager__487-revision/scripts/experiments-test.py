

# ---- scratch experiment (not part of any commit): two assignments at one port ----


def _exp_dialog(settings_window, qapp):
    return vm_settings.device_list.PCIDeviceListWindow(
        vm=settings_window.vm,
        qapp=qapp,
        dev_list=settings_window.dev_list,
        no_strict_reset_list=settings_window.new_strict_reset_list,
        parent=settings_window,
    )


def _exp_show(tag, dialog):
    rows = [dialog.device_list.item(i) for i in range(dialog.device_list.count())]
    print(f"EXP {tag} rows:", [(r.text(), r.isSelected()) for r in rows])


def _exp_apply(tag, settings_window):
    calls = []
    coll = settings_window.vm.devices["pci"]

    def rec(kind):
        def f(ass):
            calls.append((kind, ass.device_id, ass.port_id, dict(ass.options)))
        return f

    with mock.patch.object(coll, "assign", side_effect=rec("assign")), mock.patch.object(
        coll, "unassign", side_effect=rec("unassign")
    ):
        msg = settings_window.__apply_devices_tab__()
    print(f"EXP {tag} apply msg={msg} calls:")
    for c in calls:
        print(f"EXP {tag}   {c}")


@pytest.mark.parametrize("settings_fixture", ["test-pci-dev"], indirect=True)
def test_zz_exp_select_one_row(settings_fixture, qapp):
    # neither assignment has the option; the user selects only the present device
    settings_window, _page, vm_name = settings_fixture
    print("EXP A Assigned reply:", settings_window.qubesapp.expected_calls[
        (vm_name, "admin.vm.device.pci.Assigned", None, None)])
    dialog = _exp_dialog(settings_window, qapp)
    _exp_show("A initial", dialog)
    for i in range(dialog.device_list.count()):
        if "Important Device" in dialog.device_list.item(i).text():
            dialog.device_list.item(i).setSelected(True)
    dialog.save_and_apply()
    print("EXP A list after OK:", settings_window.new_strict_reset_list)
    _exp_apply("A", settings_window)
    _exp_show("A reopened in the same window", _exp_dialog(settings_window, qapp))


@pytest.mark.parametrize("settings_fixture", ["test-pci-dev"], indirect=True)
def test_zz_exp_option_on_present_only(settings_fixture, qapp):
    # the option is set (for example with qvm-device) on the present device only
    old_window, _page, vm_name = settings_fixture
    qubesapp = old_window.qubesapp
    key = (vm_name, "admin.vm.device.pci.Assigned", None, None)
    lines = qubesapp.expected_calls[key][2:].decode().splitlines()
    lines = [l + " _no-strict-reset='True'" if "0x1234" in l else l for l in lines]
    qubesapp.expected_calls[key] = b"0\x00" + "".join(l + "\n" for l in lines).encode()
    print("EXP B Assigned reply:", qubesapp.expected_calls[key])
    settings_window = vm_settings.VMSettingsWindow(
        qubesapp.domains[vm_name], "devices", qapp, qubesapp
    )
    print("EXP B list at start:", settings_window.current_strict_reset_list)
    dialog = _exp_dialog(settings_window, qapp)
    _exp_show("B initial", dialog)
    # unselect only the present device's row
    for i in range(dialog.device_list.count()):
        if "Important Device" in dialog.device_list.item(i).text():
            dialog.device_list.item(i).setSelected(False)
    dialog.save_and_apply()
    print("EXP B list after unselecting the present row:", settings_window.new_strict_reset_list)
    _exp_apply("B1", settings_window)
    dialog = _exp_dialog(settings_window, qapp)
    dialog.device_list.clearSelection()
    dialog.save_and_apply()
    print("EXP B list after unselecting both rows:", settings_window.new_strict_reset_list)
    _exp_apply("B2", settings_window)


@pytest.mark.parametrize("settings_fixture", ["test-pci-dev"], indirect=True)
def test_zz_exp_replace(settings_fixture, qapp):
    # only the lost device's assignment has the option; the user replaces it
    # with the present device at the same port and presses Apply
    old_window, _page, vm_name = settings_fixture
    qubesapp = old_window.qubesapp
    qubesapp.expected_calls[(vm_name, "admin.vm.device.pci.Assigned", None, None)] = (
        b"0\x00dom0+00_04.3 device_id='0x8008:0x6789::p050000' port_id='00_04.3' "
        b"devclass='pci' backend_domain='dom0' mode='required' "
        b"frontend_domain='test-pci-dev' _no-strict-reset='True'\n"
    )
    qubesapp.expected_calls[("dom0", "admin.deviceclass.List", "details", None)] = (
        b"0\x00pci assignment_modes=required\n"
    )
    window = vm_settings.VMSettingsWindow(
        qubesapp.domains[vm_name], "devices", qapp, qubesapp
    )
    sel = window.dev_list.selected_list
    avail = window.dev_list.available_list
    print("EXP R selected at start:", [sel.item(i).text() for i in range(sel.count())])
    print("EXP R list at start:", window.current_strict_reset_list)
    for i in range(sel.count()):
        sel.item(i).setSelected("unknown" in sel.item(i).text())
    window.dev_list.remove_selected_button.click()
    for i in range(avail.count()):
        avail.item(i).setSelected("Important Device" in avail.item(i).text())
    window.dev_list.add_selected_button.click()
    print("EXP R selected after the swap:", [sel.item(i).text() for i in range(sel.count())])
    _exp_show("R dialog after the swap", _exp_dialog(window, qapp))
    _exp_apply("R", window)
