import asyncio
import json
import logging
import pathlib
import sys
import tempfile
from unittest import mock

from qrexec.policy import parser
from qrexec.policy.utils import PolicyCache
from qrexec.tools import qrexec_policy_exec as pe
import qrexec

print("using qrexec from", pathlib.Path(qrexec.__file__).parent.parent)


def domain(uuid, **kw):
    d = {
        "tags": [],
        "type": "AppVM",
        "default_dispvm": None,
        "template_for_dispvms": False,
        "power_state": "Running",
        "icon": "red",
        "guivm": None,
        "uuid": uuid,
    }
    d.update(kw)
    return d


def make_sys():
    return {
        "domains": {
            "dom0": domain(
                "00000000-0000-0000-0000-000000000000",
                type="AdminVM",
                icon="black",
            ),
            "work": domain(
                "11111111-1111-1111-1111-111111111111",
                tags=["can-call"],
                guivm="sys-gui",
            ),
            "vault": domain("22222222-2222-2222-2222-222222222222"),
            "sys-gui": domain("33333333-3333-3333-3333-333333333333"),
        }
    }


async def scenario(label, rule, answer, change_guivm):
    sysinfo = make_sys()
    calls = []
    with tempfile.TemporaryDirectory() as d:
        pdir = pathlib.Path(d)
        (pdir / "50-test.policy").write_text(rule + "\n")
        cache = PolicyCache([pdir], use_legacy=False)

        async def fake_service(guivm, service, source, params):
            calls.append((guivm, service, params.get("resolution")))
            if service == "policy.Ask":
                if change_guivm:
                    sysinfo["domains"]["work"]["guivm"] = "dom0"
                return answer
            return ""

        def fake_qubesd(dest, method, arg=None, payload=None):
            assert method == "internal.GetSystemInfo", method
            return json.dumps(sysinfo).encode()

        with mock.patch(
            "qrexec.tools.qrexec_policy_exec.call_socket_service", fake_service
        ), mock.patch("qrexec.utils.qubesd_call", fake_qubesd):
            result = await pe.handle_request(
                "work",
                "vault",
                "service+arg",
                logging.getLogger("policy"),
                policy_cache=cache,
            )
    verdict = [l for l in result.splitlines() if l.startswith("result=")]
    print(f"{label:62} -> {' '.join(verdict):12} calls={calls}")


async def direct_caller():
    sysinfo = make_sys()
    calls = []
    policy = parser.StringPolicy(policy="service * @tag:can-call vault ask")
    req = parser.Request(
        "service",
        "+arg",
        "work",
        "vault",
        system_info=sysinfo,
        **pe.prepare_resolution_types(
            just_evaluate=False,
            assume_yes_for_ask=False,
            allow_resolution_type=pe.LogAllowedResolution,
        ),
    )
    resolution = policy.evaluate(req)

    async def fake_service(guivm, service, source, params):
        calls.append((guivm, service, params.get("resolution")))
        return "allow:vault"

    def fake_qubesd(dest, method, arg=None, payload=None):
        assert method == "internal.GetSystemInfo", method
        return json.dumps(sysinfo).encode()

    with mock.patch(
        "qrexec.tools.qrexec_policy_exec.call_socket_service", fake_service
    ), mock.patch("qrexec.utils.qubesd_call", fake_qubesd):
        result = await resolution.execute()
    lines = result.splitlines()
    verdict = lines[1] if len(lines) > 1 else result
    print(
        f"{'direct AgentAskResolution (StringPolicy, no handle_request)':62}"
        f" -> {verdict:12} calls={calls}"
    )


async def main():
    notify = "service * @tag:can-call vault ask notify=yes"
    default = "service * @tag:can-call vault ask"
    await scenario("revoked GuiVM, allow reply (ask notify=yes)", notify, "allow:vault", True)
    await scenario("revoked GuiVM, deny reply (ask notify=yes)", notify, "deny", True)
    await scenario("revoked GuiVM, garbage reply (default ask)", default, "garbage", True)
    await scenario("revoked GuiVM, empty reply (default ask)", default, "", True)
    await scenario("GuiVM kept, deny reply (ask notify=yes)", notify, "deny", False)
    await direct_caller()


asyncio.run(main())
