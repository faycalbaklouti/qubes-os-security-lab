import pathlib
from unittest import mock
import pytest
from qrexec import exc
from qrexec.policy import parser
from qrexec.tools import qrexec_policy_exec


def make_system_info():
    domains = {
        "dom0": {
            "tags": [],
            "type": "AdminVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": None,
            "icon": "appvm-black",
            "label": "0x000000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "00000000-0000-0000-0000-000000000000",
        },
        "untrusted": {
            "tags": ["created-by-dom0", "guivm-sys-gui"],
            "type": "AppVM",
            "default_dispvm": "default-dvm",
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "sys-gui",
            "icon": "appvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "e2142586-ed58-4aec-ba2e-fdeb2b52df6a",
        },
        "work": {
            "tags": ["created-by-dom0", "guivm-dom0"],
            "type": "AppVM",
            "default_dispvm": "default-dvm",
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "appvm-blue",
            "label": "0x3465a4",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "507699da-58d4-4bf9-8bf6-9f5b3d21b0d3",
        },
        "vault": {
            "tags": ["created-by-dom0", "guivm-dom0"],
            "type": "AppVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "appvm-black",
            "label": "0x000000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "007ec3fc-79e1-4bf1-a68f-4aec16504e6e",
        },
        "sys-gui": {
            "tags": ["created-by-dom0", "guivm-dom0"],
            "type": "AppVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "appvm-black",
            "label": "0x000000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "11111111-1111-4111-8111-111111111111",
        },
        "default-dvm": {
            "tags": ["created-by-dom0", "guivm-dom0", "untrusted-dvm-tag"],
            "type": "AppVM",
            "default_dispvm": "default-dvm",
            "template_for_dispvms": True,
            "power_state": "Halted",
            "guivm": "dom0",
            "icon": "appvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "856a7012-7bbc-4d44-89ee-06e2a427805e",
        },
        "disp1234": {
            "tags": ["created-by-work", "guivm-dom0"],
            "type": "DispVM",
            "template": "default-dvm",
            "default_dispvm": "default-dvm",
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "dispvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "22222222-2222-4222-8222-222222222222",
        },
        "relay-vm": {
            "tags": ["created-by-dom0", "guivm-dom0"],
            "type": "AppVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "appvm-green",
            "label": "0x00ff00",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "33333333-3333-4333-8333-333333333333",
        },
        "remote-vault": {
            "tags": ["relayvm-relay-vm"],
            "type": "RemoteVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Halted",
            "guivm": None,
            "icon": "appvm-black",
            "label": "0x000000",
            "internal": None,
            "relayvm": "relay-vm",
            "transport_rpc": "qubesair.SSHProxy",
            "uuid": "44444444-4444-4444-8444-444444444444",
        },
        "remote-disposable": {
            "tags": ["relayvm-relay-vm"],
            "type": "RemoteVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Halted",
            "guivm": None,
            "icon": "appvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": "relay-vm",
            "transport_rpc": "qubesair.SSHProxy",
            "uuid": "55555555-5555-4555-8555-555555555555",
        },
    }
    for k, v in list(domains.items()):
        v["name"] = k
        domains["uuid:" + v["uuid"]] = v
    return {"domains": domains}


def test_h02_01_remotevm_redirect_and_dom0_policy_source():
    sys_info = make_system_info()
    pol = parser.StringPolicy(policy={
        "__main__": (
            "qubes.OpenInVM * work remote-vault allow target=remote-disposable\n"
            "admin.vm.List * remote-vault dom0 allow\n"
        )
    })
    req1 = parser.Request(
        "qubes.OpenInVM", "+", "work", "remote-vault", system_info=sys_info
    )
    res1 = pol.evaluate(req1)
    import asyncio
    out1 = asyncio.run(res1.execute())
    assert "service=qubesair.SSHProxy+remote-disposable+qubes.OpenInVM+" in out1

    req2 = parser.Request(
        "admin.vm.List", "+", "relay-vm", "dom0",
        system_info=sys_info, requested_source="remote-vault"
    )
    res2 = pol.evaluate(req2)
    out2 = asyncio.run(res2.execute())
    assert "policy_source=remote-vault" in out2


def test_h02_02_guivm_cannot_approve_dom0_vault():
    sys_info = make_system_info()
    pol = parser.StringPolicy(policy={
        "__main__": "qubes.OpenInVM * @anyvm @anyvm ask\n"
    })
    with mock.patch("qrexec.utils.get_system_info", return_value=sys_info), \
         mock.patch("qrexec.policy.parser.FilePolicy", return_value=pol), \
         mock.patch("qrexec.tools.qrexec_policy_exec.call_socket_service",
                    new=mock.AsyncMock(return_value="allow:vault")) as mock_ask:
        retval = qrexec_policy_exec.get_result(
            ["untrusted", "vault", "qubes.OpenInVM+"]
        )
        assert retval == "result=deny"
        assert mock_ask.mock_calls == []


def test_h02_03_dispvm_source_tokens_match():
    sys_info = make_system_info()
    pol = parser.StringPolicy(policy={
        "__main__": (
            "qubes.VMShell * @dispvm:default-dvm @anyvm deny\n"
            "qubes.VMShell * @anyvm @anyvm allow\n"
        )
    })
    req = parser.Request(
        "qubes.VMShell", "+", "disp1234", "work", system_info=sys_info
    )
    with pytest.raises(exc.AccessDenied):
        pol.evaluate(req)

    pol_tag = parser.StringPolicy(policy={
        "__main__": (
            "qubes.VMShell * @dispvm:@tag:untrusted-dvm-tag @anyvm deny\n"
            "qubes.VMShell * @anyvm @anyvm allow\n"
        )
    })
    with pytest.raises(exc.AccessDenied):
        pol_tag.evaluate(req)


def test_h02_04_dispvm_uuid_deny_and_ask_normalization():
    sys_info = make_system_info()
    dvm_uuid = sys_info["domains"]["default-dvm"]["uuid"]
    pol = parser.StringPolicy(policy={
        "__main__": (
            f"qubes.OpenURL * work @dispvm:uuid:{dvm_uuid} deny\n"
            "qubes.OpenURL * work @dispvm allow\n"
        )
    })
    req = parser.Request(
        "qubes.OpenURL", "+", "work", "@dispvm", system_info=sys_info
    )
    with pytest.raises(exc.AccessDenied):
        pol.evaluate(req)

    pol_ask = parser.StringPolicy(policy={
        "__main__": (
            "qubes.OpenURL * work @dispvm:default-dvm deny\n"
            "qubes.OpenURL * work dom0 deny\n"
            "qubes.OpenURL * work @dispvm ask\n"
            "qubes.OpenURL * work @adminvm ask\n"
            "qubes.OpenURL * work vault ask\n"
        )
    })
    req_ask = parser.Request(
        "qubes.OpenURL", "+", "work", "vault", system_info=sys_info
    )
    targets = pol_ask.collect_targets_for_ask(req_ask)
    assert "@dispvm:default-dvm" not in targets
    assert "dom0" not in targets
    assert "vault" in targets


def test_h02_05_dispvm_source_mismatch_default_dispvm_and_uuid_ask_icons():
    import asyncio
    from qrexec.utils import sanitize_domain_name

    sys_info = make_system_info()
    # Add a DispVM whose template ('default-dvm') has default_dispvm=None or
    # differs from the DispVM's own default_dispvm, plus a late tag on template
    sys_info["domains"]["default-dvm"]["default_dispvm"] = None
    sys_info["domains"]["default-dvm"]["tags"].append("late-added-tag")
    sys_info["domains"]["disp1234"]["default_dispvm"] = None

    pol_deny = parser.StringPolicy(policy={
        "__main__": (
            "qubes.VMShell * @dispvm:default-dvm @anyvm deny\n"
            "qubes.VMShell * @anyvm @anyvm allow\n"
        )
    })
    with pytest.raises(exc.AccessDenied):
        pol_deny.evaluate(
            parser.Request("qubes.VMShell", "+", "disp1234", "work", system_info=sys_info)
        )

    pol_late_tag = parser.StringPolicy(policy={
        "__main__": (
            "qubes.VMShell * @dispvm:@tag:late-added-tag @anyvm deny\n"
            "qubes.VMShell * @anyvm @anyvm allow\n"
        )
    })
    with pytest.raises(exc.AccessDenied):
        pol_late_tag.evaluate(
            parser.Request("qubes.VMShell", "+", "disp1234", "work", system_info=sys_info)
        )

    # Non-dom0 GuiVM ask when request.source is 'uuid:<uuid>' and template_for_dispvms=False
    sys_info["domains"]["peer-gui"] = {
        "name": "peer-gui",
        "tags": ["created-by-dom0", "guivm-sys-gui"],
        "type": "AppVM",
        "default_dispvm": None,
        "template_for_dispvms": False,
        "power_state": "Running",
        "guivm": "sys-gui",
        "icon": "appvm-green",
        "label": "0x00ff00",
        "internal": None,
        "relayvm": None,
        "transport_rpc": None,
        "uuid": "66666666-6666-4666-8666-666666666666",
    }
    sys_info["domains"]["uuid:66666666-6666-4666-8666-666666666666"] = sys_info["domains"]["peer-gui"]

    captured = {}

    async def fake_socket(guivm, service, source_domain, params):
        captured.update(params)
        return "deny"

    pol_ask = parser.StringPolicy(policy={"__main__": "qubes.OpenInVM * @anyvm @anyvm ask\n"})
    src_uuid = "uuid:" + sys_info["domains"]["untrusted"]["uuid"]
    req_ask = parser.Request(
        "qubes.OpenInVM", "+", src_uuid, "peer-gui",
        system_info=sys_info,
        ask_resolution_type=qrexec_policy_exec.AgentAskResolution,
    )
    res_ask = pol_ask.evaluate(req_ask)
    with mock.patch("qrexec.tools.qrexec_policy_exec.call_socket_service", side_effect=fake_socket):
        with pytest.raises(exc.AccessDenied):
            asyncio.run(res_ask.execute())

    assert captured["source"] == "untrusted"
    assert "untrusted" in captured["icons"]
    assert "peer-gui" in captured["icons"]
    for key in captured["icons"]:
        vm_name = key[len("@dispvm:"):] if key.startswith("@dispvm:") else key
        sanitize_domain_name(vm_name, assert_sanitized=True)
