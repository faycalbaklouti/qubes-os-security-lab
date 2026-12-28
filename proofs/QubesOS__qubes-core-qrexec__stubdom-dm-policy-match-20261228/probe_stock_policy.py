"""Run the real qrexec-policy-exec handle_request() on stock-style policy lines for a qube and for
its device-model stubdomain (<name>-dm), the way qrexec-policy-daemon does for a call that
qrexec-daemon forwards.  Usage: PYTHONPATH=<checkout> python3 probe_stock_policy.py"""
import asyncio
import logging
import types
from unittest import mock

import qrexec
from qrexec.policy import parser
from qrexec.tools import qrexec_policy_exec

UUID0 = "00000000-0000-0000-0000-000000000000"


def dom(n, tags=(), guivm="dom0", dispvm_template=False, typ="AppVM"):
    return {
        "tags": list(tags), "type": typ, "default_dispvm": "default-dvm",
        "template_for_dispvms": dispvm_template, "power_state": "Running",
        "icon": "red", "label": "red", "guivm": guivm if typ != "AdminVM" else None,
        "uuid": "11111111-0000-0000-0000-%012d" % n, "name": "",
    }


domains = {
    "dom0": dict(dom(0, typ="AdminVM"), uuid=UUID0),
    "anon-ws": dom(1, tags=["anon-vm"]),   # HVM with stubdom-qrexec, tagged like a Whonix workstation
    "work": dom(2),                        # HVM with stubdom-qrexec
    "sys-usb": dom(3),
    "target": dom(4),
    "default-dvm": dom(5, dispvm_template=True),
}
for k, v in domains.items():
    v["name"] = k
for k, v in list(domains.items()):
    domains["uuid:" + v["uuid"]] = v
system_info = {"domains": domains}

POLICY = """\
qubes.ConnectTCP        *           @anyvm          @anyvm      deny
qubes.Filecopy          *           @anyvm          @anyvm      ask
qubes.GetDate           *           @tag:anon-vm    @anyvm      deny
qubes.GetDate           *           @anyvm          @anyvm      allow target=dom0
qubes.VMShell           *           @anyvm          @dispvm     allow
qubes.VMShell           *           @anyvm          @anyvm      deny
qubes.USB               +1-1        anon-ws-dm      sys-usb     allow user=root
qubes.USB               +3-3        anon-ws-dm      sys-usb     allow user=root notify=yes
qubes.NotifyUpdates     *           @anyvm          dom0        allow notify=yes
"""
policy = parser.StringPolicy(policy=POLICY)
cache = types.SimpleNamespace(get_policy=lambda: policy)

CALLS = [
    ("anon-ws", "@default", "qubes.GetDate+"),
    ("anon-ws-dm", "@default", "qubes.GetDate+"),
    ("work", "@default", "qubes.GetDate+"),
    ("work-dm", "@default", "qubes.GetDate+"),
    ("work-dm", "target", "qubes.ConnectTCP+22"),
    ("work-dm", "target", "qubes.Filecopy+"),
    ("work-dm", "@dispvm", "qubes.VMShell+"),
    ("work-dm", "dom0", "qubes.NotifyUpdates+"),
    ("work", "dom0", "qubes.NotifyUpdates+"),
    ("anon-ws-dm", "sys-usb", "qubes.USB+1-1"),
    ("anon-ws-dm", "sys-usb", "qubes.USB+2-2"),
    ("anon-ws-dm", "sys-usb", "qubes.USB+3-3"),
]


async def one(source, target, svc):
    calls = []

    async def fake_call(guivm, service, source_domain, params):
        calls.append((guivm, service, params.get("resolution", "ask")))
        return "allow:target" if service == "policy.Ask" else ""

    with mock.patch.object(qrexec_policy_exec, "call_socket_service", fake_call):
        try:
            res = await qrexec_policy_exec.handle_request(
                source, target, svc, logging.getLogger("probe"), policy_cache=cache,
                system_info=system_info,
            )
            first = res.replace("\n", " ")[:46]
        except Exception as e:  # pylint: disable=broad-except
            first = "EXC %s(%s)" % (type(e).__name__, e)
    return first, calls


logging.basicConfig(level=logging.CRITICAL)
print("%-11s -> %-8s %-20s %-48s %s" % ("source", "target", "service", "outcome", "agent calls"))
for source, target, svc in CALLS:
    out, calls = asyncio.run(one(source, target, svc))
    print("%-11s -> %-8s %-20s %-48s %s" % (source, target, svc, out, calls or "-"))
