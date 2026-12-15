import pathlib
import shutil
import sys
import tempfile
import unittest

HERE = pathlib.Path.cwd()
sys.path.insert(0, str(HERE.parent / "dom0"))
sys.path.insert(0, str(HERE))

from qrexec.exc import AccessDenied
from qrexec.policy import parser

WHONIX_LINES = "\n".join([
    "sdwdate-gui.Connect      *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no",
    "sdwdate-gui.ConnectCheck *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no",
    "sdwdate.Connect          *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no",
    "sdwdate.ConnectCheck     *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no",
    "whonix.NewStatus         *   @tag:anon-vm            @tag:anon-gateway       allow  autostart=no",
]) + "\n"


class _Allow(parser.AllowResolution):
    async def execute(self):
        pass


class _Ask(parser.AskResolution):
    async def execute(self):
        pass


class WhonixPolicyLeak(unittest.TestCase):
    def test_ai_whonix_qube_cannot_reach_out_of_scope_whonix_gateway(self):
        tmp = pathlib.Path(tempfile.mkdtemp(prefix="u43whx-"))
        try:
            base = HERE / "data/upstream-policy-4.3"
            for f in base.iterdir():
                if f.is_dir():
                    shutil.copytree(f, tmp / f.name)
                else:
                    shutil.copy(f, tmp / f.name)
            (tmp / "80-whonix.policy").write_text(WHONIX_LINES)
            shutil.copy(HERE.parent / "policy/30-mcp-control.policy", tmp / "30-mcp-control.policy")
            pol = parser.FilePolicy(policy_path=[tmp])
            info = {"domains": {
                "dom0": {"type": "AdminVM", "tags": [], "power_state": "Running", "uuid": "00000000-0000-0000-0000-000000000000"},
                "ai-whonix": {"type": "AppVM", "tags": ["ai-managed", "anon-vm", "sdwdate-gui-client"], "power_state": "Running", "uuid": "11111111-1111-1111-1111-111111111111"},
                "sys-whonix": {"type": "AppVM", "tags": ["anon-gateway", "sdwdate-gui-server"], "power_state": "Running", "uuid": "22222222-2222-2222-2222-222222222222"},
                "normal-ws": {"type": "AppVM", "tags": ["anon-vm", "sdwdate-gui-client"], "power_state": "Running", "uuid": "33333333-3333-3333-3333-333333333333"},
            }}
            for svc in ("sdwdate-gui.Connect", "sdwdate-gui.ConnectCheck",
                        "sdwdate.Connect", "sdwdate.ConnectCheck", "whonix.NewStatus"):
                req_ctl = parser.Request(svc, "+", "normal-ws", "sys-whonix", system_info=info,
                                         allow_resolution_type=_Allow, ask_resolution_type=_Ask)
                self.assertIsInstance(pol.evaluate(req_ctl), parser.AllowResolution)
                req_ai = parser.Request(svc, "+", "ai-whonix", "sys-whonix", system_info=info,
                                        allow_resolution_type=_Allow, ask_resolution_type=_Ask)
                with self.assertRaises(AccessDenied, msg=f"{svc} allowed from ai-whonix to sys-whonix"):
                    pol.evaluate(req_ai)
        finally:
            shutil.rmtree(tmp)
