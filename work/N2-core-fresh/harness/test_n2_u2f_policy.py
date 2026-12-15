# N2 harness (not upstream): does the U2F page of Qubes Global Config write
# policy that allows more than what is selected in the UI?
#
# Runs inside a copy of qubes-desktop-linux-manager c3585049 (post) with the
# repo's own fixtures (real U2FPolicyHandler, real glade file, mock qubesd).
# The rules handed to PolicyManager.save_rules() are turned into text and
# evaluated with the real qrexec policy parser (qubes-core-qrexec af105736)
# for every (service, source qube, target) combination.
#
# pylint: skip-file
# type: ignore
import itertools
import json
import os
import uuid
from unittest.mock import patch

import pytest
from qrexec.exc import AccessDenied
from qrexec.policy import parser
from qrexec.tests.policy.parser import patch_system_info

from ..global_config.usb_devices import U2FPolicyHandler

OUT = os.environ.get("N2_OUT")
SERVICES = ("ctap.GetInfo", "ctap.ClientPin", "u2f.Authenticate", "u2f.Register")
CANDIDATES = ("vault", "fedora-35")  # qubes with supported-service.qubes-ctap-proxy

COMBOS = []
for n in range(1, len(CANDIDATES) + 1):
    for enabled in itertools.combinations(CANDIDATES, n):
        reg_modes = [("off", ())] + [("all", ())]
        for k in range(1, len(enabled) + 1):
            for reg in itertools.combinations(enabled, k):
                reg_modes.append(("some", reg))
        blanket_sets = [()]
        for k in range(1, len(enabled) + 1):
            blanket_sets.extend(itertools.combinations(enabled, k))
        for (reg_mode, reg), blanket in itertools.product(reg_modes, blanket_sets):
            COMBOS.append((enabled, reg_mode, reg, blanket))


def system_info_for(qapp):
    domains = {}
    for vm in qapp.domains:
        domains[vm.name] = {
            "tags": [],
            "type": vm.klass,
            "default_dispvm": "default-dvm",
            "template_for_dispvms": False,
            "power_state": "Running",
            "uuid": str(uuid.uuid5(uuid.NAMESPACE_DNS, vm.name)),
        }
    return patch_system_info({"domains": domains})


def allowed(policy, system_info, service, source, target):
    request = parser.Request(service, "+", source, target, system_info=system_info)
    try:
        resolution = policy.evaluate(request)
    except AccessDenied:
        return False
    assert isinstance(resolution, parser.AllowResolution), resolution
    return True


def saved_policy_text(handler):
    with patch.object(handler.policy_manager, "save_rules") as mock_save, patch(
        "qubes_config.global_config.usb_devices.apply_feature_change"
    ), patch("qubes_config.global_config.usb_devices.show_error"):
        handler.save()
    if not mock_save.mock_calls:
        return None  # selection equals the loaded state: nothing is written
    assert len(mock_save.mock_calls) == 1
    _, rules, _ = mock_save.mock_calls[0].args
    return "\n".join(str(rule) for rule in rules) + "\n"


def record(entry):
    if OUT:
        with open(OUT, "a", encoding="utf-8") as fd:
            fd.write(json.dumps(entry) + "\n")


@pytest.mark.parametrize("enabled,reg_mode,reg,blanket", COMBOS)
def test_n2_u2f_policy_breadth(
    test_qapp, test_policy_manager, real_builder, enabled, reg_mode, reg, blanket
):
    sys_usb = test_qapp.domains["sys-usb"]
    handler = U2FPolicyHandler(test_qapp, test_policy_manager, real_builder, {sys_usb})
    handler.enable_check.set_active(True)
    handler.enable_some_handler.clear()
    for name in enabled:
        handler.enable_some_handler.add_selected_vm(test_qapp.domains[name])
    handler.register_some_handler.clear()
    handler.blanket_handler.clear()
    if reg_mode == "off":
        handler.register_check.set_active(False)
    else:
        handler.register_check.set_active(True)
        if reg_mode == "all":
            handler.register_all_radio.set_active(True)
        else:
            handler.register_some_radio.set_active(True)
            for name in reg:
                handler.register_some_handler.add_selected_vm(test_qapp.domains[name])
    handler.blanket_check.set_active(bool(blanket))
    for name in blanket:
        handler.blanket_handler.add_selected_vm(test_qapp.domains[name])

    text = saved_policy_text(handler)
    if text is None:
        record(
            {
                "case": "enabled",
                "enabled": enabled,
                "register": [reg_mode, reg],
                "blanket": blanket,
                "policy_text": None,
                "note": "no unsaved change, save() wrote nothing",
            }
        )
        return
    policy = parser.StringPolicy(policy={"__main__": text})
    info = system_info_for(test_qapp)
    sources = [vm.name for vm in test_qapp.domains if vm.klass != "AdminVM"]
    targets = [vm.name for vm in test_qapp.domains]

    matrix = {}
    unexpected = []
    for service, source, target in itertools.product(SERVICES, sources, targets):
        if source == target:
            continue
        got = allowed(policy, info, service, source, target)
        if service.startswith("ctap."):
            want = target == "sys-usb" and source in enabled
        elif service == "u2f.Authenticate":
            want = target == "sys-usb" and source in blanket
        else:  # u2f.Register
            if reg_mode == "all":
                want = target == "sys-usb"
            elif reg_mode == "some":
                want = target == "sys-usb" and source in reg
            else:
                want = False
        if got:
            matrix.setdefault(service, []).append(f"{source}->{target}")
        if got != want:
            unexpected.append([service, source, target, got, want])
    record(
        {
            "case": "enabled",
            "enabled": enabled,
            "register": [reg_mode, reg],
            "blanket": blanket,
            "policy_text": text,
            "allowed": matrix,
            "unexpected": unexpected,
        }
    )
    assert not unexpected


def test_n2_u2f_policy_disabled(test_qapp, test_policy_manager, real_builder):
    sys_usb = test_qapp.domains["sys-usb"]
    handler = U2FPolicyHandler(test_qapp, test_policy_manager, real_builder, {sys_usb})
    assert handler.enable_check.get_active()  # conftest: vault has the service
    handler.enable_check.set_active(False)
    text = saved_policy_text(handler)
    assert text is not None
    policy = parser.StringPolicy(policy={"__main__": text})
    info = system_info_for(test_qapp)
    sources = [vm.name for vm in test_qapp.domains if vm.klass != "AdminVM"]
    targets = [vm.name for vm in test_qapp.domains]
    still_allowed = [
        [service, source, target]
        for service, source, target in itertools.product(SERVICES, sources, targets)
        if source != target and allowed(policy, info, service, source, target)
    ]
    record({"case": "disabled", "policy_text": text, "allowed": still_allowed})
    assert not still_allowed
