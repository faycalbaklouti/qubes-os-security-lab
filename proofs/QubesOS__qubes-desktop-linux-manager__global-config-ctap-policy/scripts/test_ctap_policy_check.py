from unittest.mock import patch

from qrexec.exc import AccessDenied
from qrexec.policy import parser

from ..global_config.usb_devices import U2FPolicyHandler

POLICY_FILE = "50-config-u2f"
ARGUMENTS = ("+get-pin-retries", "+set-pin", "+change-pin", "+")
SPLIT_DENY = (
    "ctap.ClientPin +set-pin @anyvm @anyvm deny\n"
    "ctap.ClientPin +change-pin @anyvm @anyvm deny\n"
)
OLD_DENY_ALL = (
    "u2f.Authenticate * @anyvm @anyvm deny\n"
    "u2f.Register * @anyvm @anyvm deny\n"
    "policy.RegisterArgument +u2f.Register @anyvm @anyvm deny\n"
)


def system_info(*names):
    domains = {}
    for number, name in enumerate(("dom0",) + names):
        entry = {
            "name": name,
            "tags": [],
            "type": "AdminVM" if name == "dom0" else "AppVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "uuid": f"00000000-0000-0000-0000-00000000000{number}",
        }
        domains[name] = entry
        domains["uuid:" + entry["uuid"]] = entry
    return {"domains": domains}


def resolution(policy_text, source, target, argument):
    policy = parser.StringPolicy(policy={"__main__": policy_text})
    request = parser.Request(
        "ctap.ClientPin",
        argument,
        source,
        target,
        system_info=system_info(source, target),
    )
    try:
        return type(policy.evaluate(request)).__name__
    except AccessDenied:
        return "AccessDenied"


def saved_text(handler):
    with patch.object(handler.policy_manager, "save_rules") as save, patch(
        "qubes_config.global_config.usb_devices.apply_feature_change"
    ):
        handler.save()
    _, rules, _ = save.mock_calls[0].args
    return "".join(f"{rule}\n" for rule in rules)


def errors_after_loading(test_qapp, test_policy_manager, real_builder, text):
    test_policy_manager.policy_client.files[POLICY_FILE] = text
    test_policy_manager.policy_client.file_tokens[POLICY_FILE] = "55"
    sys_usb = test_qapp.domains["sys-usb"]
    handler = U2FPolicyHandler(test_qapp, test_policy_manager, real_builder, {sys_usb})
    errors = [str(rule) for rule in handler.error_handler.get_errors()]
    return errors, handler.error_handler.error_box.get_visible()


def handler_with_second_qube_enabled(test_qapp, test_policy_manager, real_builder):
    sys_usb = test_qapp.domains["sys-usb"]
    handler = U2FPolicyHandler(test_qapp, test_policy_manager, real_builder, {sys_usb})
    assert [str(vm) for vm in handler.enable_some_handler.selected_vms] == ["vault"]
    handler.enable_some_handler.add_selected_vm(test_qapp.domains["fedora-35"])
    return handler


def show(title, text):
    print(f"\n--- {title}")
    print(text, end="")


def test_enabled_qube_may_call_client_pin_with_any_argument(
    test_qapp, test_policy_manager, real_builder
):
    handler = handler_with_second_qube_enabled(test_qapp, test_policy_manager, real_builder)

    generated = saved_text(handler)
    show("rules that save() writes with the qubes 'vault' and 'fedora-35' enabled", generated)
    assert "ctap.ClientPin\t*\tvault\tsys-usb\tallow\n" in generated

    for argument in ARGUMENTS:
        result = resolution(generated, "vault", "sys-usb", argument)
        print(f"  ctap.ClientPin {argument:<17} vault -> sys-usb: {result}")
        assert result == "AllowResolution"

    show("the same rules below deny rules for set-pin and change-pin", SPLIT_DENY)
    for argument in ARGUMENTS:
        result = resolution(SPLIT_DENY + generated, "vault", "sys-usb", argument)
        print(f"  ctap.ClientPin {argument:<17} vault -> sys-usb: {result}")
        expected = "AccessDenied" if argument in ("+set-pin", "+change-pin") else "AllowResolution"
        assert result == expected


def test_own_deny_all_file_is_listed_as_unexpected_rules(
    test_qapp, test_policy_manager, real_builder
):
    sys_usb = test_qapp.domains["sys-usb"]
    handler = U2FPolicyHandler(test_qapp, test_policy_manager, real_builder, {sys_usb})
    handler.enable_check.set_active(False)
    deny_all = saved_text(handler)
    show("rules that save() writes when U2F is switched off", deny_all)

    test_qapp.expected_calls[
        ("vault", "admin.vm.feature.Get", U2FPolicyHandler.SERVICE_FEATURE, None)
    ] = (
        b"2\x00QubesFeatureNotFoundError\x00\x00"
        + str(U2FPolicyHandler.SERVICE_FEATURE).encode()
        + b"\x00"
    )

    errors, box_visible = errors_after_loading(
        test_qapp, test_policy_manager, real_builder, deny_all
    )
    print(f"\nloading that file again: error box visible = {box_visible}, rules listed:")
    for line in errors:
        print(f"  {line!r}")
    assert box_visible
    assert errors == [
        "ctap.GetInfo\t*\t@anyvm\t@anyvm\tdeny",
        "ctap.ClientPin\t*\t@anyvm\t@anyvm\tdeny",
    ]

    errors, box_visible = errors_after_loading(
        test_qapp, test_policy_manager, real_builder, OLD_DENY_ALL
    )
    print(f"\nloading the three lines without the ctap rules: error box visible = {box_visible}, rules listed: {errors}")
    assert not box_visible
    assert errors == []


def test_split_deny_rules_are_listed_as_unexpected_rules(
    test_qapp, test_policy_manager, real_builder
):
    handler = handler_with_second_qube_enabled(test_qapp, test_policy_manager, real_builder)
    generated = saved_text(handler)
    test_qapp.expected_calls[
        ("fedora-35", "admin.vm.feature.Get", U2FPolicyHandler.SERVICE_FEATURE, None)
    ] = b"0\x001"

    errors, box_visible = errors_after_loading(
        test_qapp, test_policy_manager, real_builder, SPLIT_DENY + generated
    )
    show("file with deny rules for set-pin and change-pin above the generated rules", SPLIT_DENY + generated)
    print(f"\nloading that file: error box visible = {box_visible}, rules listed:")
    for line in errors:
        print(f"  {line!r}")
    assert box_visible
    assert errors == [
        "ctap.ClientPin\t+set-pin\t@anyvm\t@anyvm\tdeny",
        "ctap.ClientPin\t+change-pin\t@anyvm\t@anyvm\tdeny",
    ]
