"""
Deterministic defensive unit tests verifying H02 qrexec policy findings
against clean upstream qubes-core-qrexec HEAD.
"""

import asyncio
import logging
import pathlib
import sys
from unittest import mock

UPSTREAM_QREXEC = "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-qrexec"
sys.path.insert(0, UPSTREAM_QREXEC)

from qrexec import exc
from qrexec.policy import parser
from qrexec.tools import qrexec_policy_exec, qubes_policy_lint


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
            "tags": ["created-by-work", "disp-created-by-work", "guivm-dom0", "untrusted-dvm-tag"],
            "type": "DispVM",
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
        "disp-preload-hidden": {
            "tags": ["created-by-dom0", "guivm-dom0"],
            "type": "DispVM",
            "default_dispvm": "default-dvm",
            "template_for_dispvms": False,
            "power_state": "Paused",
            "guivm": "dom0",
            "icon": "dispvm-red",
            "label": "0xcc0000",
            "internal": "1",
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "33333333-3333-4333-8333-333333333333",
        },
        "relay-vm": {
            "tags": ["created-by-dom0", "guivm-dom0"],
            "type": "AppVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "appvm-green",
            "label": "0x73d216",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "44444444-4444-4444-8444-444444444444",
        },
        "remote-disposable": {
            "tags": ["relayvm-relay-vm"],
            "type": "RemoteVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": None,
            "icon": "appvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": "relay-vm",
            "transport_rpc": "qubesair.SSHProxy",
            "uuid": "55555555-5555-4555-8555-555555555555",
        },
        "remote-vault": {
            "tags": ["relayvm-relay-vm"],
            "type": "RemoteVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": None,
            "icon": "appvm-black",
            "label": "0x000000",
            "internal": None,
            "relayvm": "relay-vm",
            "transport_rpc": "qubesair.SSHProxy",
            "uuid": "66666666-6666-4666-8666-666666666666",
        },
        "disp-backup-restore": {
            "tags": ["backup-restore-mgmt", "guivm-dom0"],
            "type": "DispVM",
            "default_dispvm": None,
            "template_for_dispvms": False,
            "power_state": "Running",
            "guivm": "dom0",
            "icon": "dispvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "77777777-7777-4777-8777-777777777777",
        },
        "restored-dvm": {
            "tags": ["backup-restore-in-progress", "guivm-dom0"],
            "type": "AppVM",
            "default_dispvm": None,
            "template_for_dispvms": True,
            "power_state": "Halted",
            "guivm": "dom0",
            "icon": "appvm-red",
            "label": "0xcc0000",
            "internal": None,
            "relayvm": None,
            "transport_rpc": None,
            "uuid": "88888888-8888-4888-8888-888888888888",
        },
    }
    for name, info in list(domains.items()):
        info["name"] = name
        domains["uuid:" + info["uuid"]] = info
    return {"domains": domains}


def parse_kv(res_str: str):
    return dict(line.split("=", 1) for line in res_str.strip().splitlines())


def test_h02_01a_remotevm_ask_user_selection_overridden_by_caller_target():
    sys_info = make_system_info()
    pol = parser.StringPolicy(
        policy="""
        qubes.OpenInVM * @anyvm @dispvm allow
        qubes.OpenInVM * @anyvm @anyvm ask
        """
    )
    req = parser.Request(
        "qubes.OpenInVM",
        "+",
        "work",
        "remote-vault",
        system_info=sys_info,
    )
    ask_res = pol.evaluate(req)
    assert isinstance(ask_res, parser.AskResolution)
    # User in dom0 GUI prompt explicitly chooses 'remote-disposable' instead of 'remote-vault'
    allow_res = ask_res.handle_user_response(True, "remote-disposable")
    assert allow_res.target == "remote-disposable"
    out = parse_kv(asyncio.run(allow_res.execute()))
    # BUG: service= uses request.target ('remote-vault') instead of self.target ('remote-disposable')!
    assert out["target"] == "relay-vm"
    assert out["service"] == "qubesair.SSHProxy+remote-vault+qubes.OpenInVM+"


def test_h02_01b_remotevm_policy_target_redirect_bypass():
    sys_info = make_system_info()
    pol = parser.StringPolicy(
        policy="""
        my.Service * work @anyvm allow target=remote-disposable
        my.Service * @anyvm remote-vault deny
        """
    )
    req = parser.Request(
        "my.Service",
        "+arg",
        "work",
        "remote-vault",
        system_info=sys_info,
    )
    allow_res = pol.evaluate(req)
    out = parse_kv(asyncio.run(allow_res.execute()))
    assert allow_res.target == "remote-disposable"
    # BUG: service= ignores self.target ('remote-disposable') and sends 'remote-vault'!
    assert out["service"] == "qubesair.SSHProxy+remote-vault+my.Service+arg"


def test_h02_01c_remotevm_to_dom0_missing_policy_source():
    sys_info = make_system_info()
    pol = parser.StringPolicy(
        policy="""
        qubes.FeaturesRequest * relay-vm dom0 deny
        qubes.FeaturesRequest * @anyvm dom0 allow
        admin.vm.List * remote-vault dom0 allow target=dom0
        """
    )
    req1 = parser.Request(
        "qubes.FeaturesRequest",
        "+",
        "relay-vm",
        "dom0",
        system_info=sys_info,
        requested_source="remote-vault",
    )
    res1 = pol.evaluate(req1)
    out1 = parse_kv(asyncio.run(res1.execute()))
    assert out1["result"] == "allow"
    assert out1["target"] == "dom0"
    assert "policy_source" not in out1

    req2 = parser.Request(
        "admin.vm.List",
        "+",
        "relay-vm",
        "dom0",
        system_info=sys_info,
        requested_source="remote-vault",
    )
    res2 = pol.evaluate(req2)
    out2 = parse_kv(asyncio.run(res2.execute()))
    assert out2["result"] == "allow"
    assert out2["target"] == "dom0"
    assert "policy_source" not in out2


def test_h02_02_guivm_unilateral_ask_approval_into_dom0_vault_and_vm_leak():
    sys_info = make_system_info()
    pol = parser.StringPolicy(
        policy="""
        qubes.OpenInVM * @anyvm @dispvm allow
        qubes.OpenInVM * @anyvm @anyvm ask
        """
    )
    policy_cache = mock.MagicMock()
    policy_cache.get_policy.return_value = pol

    captured = {}

    async def fake_call_socket_service(guivm, service, source_domain, params):
        captured["guivm"] = guivm
        captured["service"] = service
        captured["params"] = params
        return "allow:vault"

    with mock.patch(
        "qrexec.tools.qrexec_policy_exec.call_socket_service",
        side_effect=fake_call_socket_service,
    ):
        result_str = asyncio.run(
            qrexec_policy_exec.handle_request(
                source="untrusted",
                intended_target="vault",
                service_and_arg="qubes.OpenInVM+",
                log=logging.getLogger("test"),
                policy_cache=policy_cache,
                system_info=sys_info,
            )
        )

    out = parse_kv(result_str)
    assert captured["guivm"] == "sys-gui"
    assert "vault" in captured["params"]["icons"]
    assert "disp-preload-hidden" in captured["params"]["icons"]
    assert "vault" in captured["params"]["targets"]
    assert out["result"] == "allow"
    assert out["target"] == "vault"


def test_h02_03_dispvm_source_tokens_silently_fail_open():
    sys_info = make_system_info()
    policy_text = """\
qubes.ClipboardPaste * @dispvm:default-dvm @anyvm deny
qubes.ClipboardPaste * @dispvm:@tag:untrusted-dvm-tag @anyvm deny
qubes.ClipboardPaste * @anyvm @anyvm allow
"""
    for line in policy_text.splitlines():
        qubes_policy_lint.parse_string_policy(line)

    pol = parser.StringPolicy(policy=policy_text)
    req = parser.Request(
        "qubes.ClipboardPaste",
        "+text",
        "disp1234",
        "work",
        system_info=sys_info,
    )
    res = pol.evaluate(req)
    assert isinstance(res, parser.AllowResolution)


def test_h02_04_collect_targets_for_ask_and_dispvm_uuid_deny_bypasses():
    sys_info = make_system_info()

    pol1 = parser.StringPolicy(
        policy="""
        qubes.OpenURL * work @dispvm:default-dvm deny
        qubes.OpenURL * @anyvm @anyvm ask
        """
    )
    req1 = parser.Request("qubes.OpenURL", "+", "work", "vault", system_info=sys_info)
    ask1 = pol1.evaluate(req1)
    assert "@dispvm:default-dvm" in ask1.targets_for_ask

    pol2 = parser.StringPolicy(
        policy="""
        qubes.OpenURL * work @dispvm deny
        qubes.OpenURL * @anyvm @anyvm ask
        """
    )
    req2 = parser.Request("qubes.OpenURL", "+", "work", "vault", system_info=sys_info)
    ask2 = pol2.evaluate(req2)
    assert "@dispvm:default-dvm" in ask2.targets_for_ask

    pol3 = parser.StringPolicy(
        policy="""
        my.AdminAsk * work dom0 deny
        my.AdminAsk * @anyvm @adminvm ask
        my.AdminAsk * @anyvm @anyvm ask
        """
    )
    req3 = parser.Request("my.AdminAsk", "+", "work", "vault", system_info=sys_info)
    ask3 = pol3.evaluate(req3)
    assert "dom0" in ask3.targets_for_ask

    dvm_uuid = sys_info["domains"]["default-dvm"]["uuid"]
    pol4 = parser.StringPolicy(
        policy=f"""
        qubes.OpenURL * work @dispvm:uuid:{dvm_uuid} deny
        qubes.OpenURL * @anyvm @dispvm allow
        """
    )
    req4 = parser.Request("qubes.OpenURL", "+", "work", "@dispvm", system_info=sys_info)
    res4 = pol4.evaluate(req4)
    assert isinstance(res4, parser.AllowResolution)
    assert res4.target == "@dispvm:default-dvm"


def test_h02_05_paranoid_backup_restore_policy_allows_preload_dispvm_max_and_mgmt_tag():
    sys_info = make_system_info()
    policy_file = pathlib.Path(
        "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy"
    )
    pol = parser.StringPolicy(policy=policy_file.read_text(encoding="utf-8"))

    for svc, arg in [
        ("admin.vm.feature.Set", "+preload-dispvm-max"),
        ("admin.vm.tag.Set", "+backup-restore-mgmt"),
        ("admin.vm.tag.Set", "+backup-restore-storage"),
    ]:
        req = parser.Request(
            svc,
            arg,
            "disp-backup-restore",
            "restored-dvm",
            system_info=sys_info,
        )
        res = pol.evaluate(req)
        assert isinstance(res, parser.AllowResolution)
        out = parse_kv(asyncio.run(res.execute()))
        assert out["result"] == "allow"
        assert out["target"] == "dom0"
