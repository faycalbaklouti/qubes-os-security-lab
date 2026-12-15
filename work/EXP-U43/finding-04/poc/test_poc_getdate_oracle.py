import pathlib
import sys
import unittest

HERE = pathlib.Path.cwd()
sys.path.insert(0, str(HERE.parent / "dom0"))
sys.path.insert(0, str(HERE))

from qrexec.exc import AccessDenied
from qrexec.policy import parser
from test_anon import AnonBase, policy_view
from test_dom0 import HUB
from test_projects import LEAD


class _Allow(parser.AllowResolution):
    async def execute(self):
        pass


class _Ask(parser.AskResolution):
    async def execute(self):
        pass


def decide(app, service, source, target):
    policy, info = policy_view(app, ours=True)
    req = parser.Request(service, "+", source, target, system_info=info,
                         allow_resolution_type=_Allow, ask_resolution_type=_Ask)
    try:
        res = policy.evaluate(req)
    except AccessDenied:
        return "deny"
    if isinstance(res, parser.AllowResolution):
        return f"allow->{res.target}"
    return "ask"


class GetDateOracle(AnonBase):
    def test_getdate_does_not_distinguish_special_targets_from_missing_names(self):
        p_hid = self.make(hub_sees=False, quota="40G")
        self.app.vm("ai-whonix", tags={"ai-managed", "anon-vm"})
        missing = decide(self.app, "qubes.GetDate", "ai-work", "no-such-qube")
        self.assertEqual(missing, "allow->dom0")
        for label, tgt in (
            ("hub", HUB),
            ("lead", LEAD),
            ("guarded", "ai-debian-13-g"),
            ("hidden-lead", p_hid.lead),
        ):
            got = decide(self.app, "qubes.GetDate", "ai-work", tgt)
            print(f"GetDate ai-work -> {label} ({tgt}): {got} (missing={missing})")
            self.assertEqual(got, missing, f"GetDate oracle on {label}")

    def test_control_whonix_getdate_stays_denied(self):
        self.app.vm("ai-whonix", tags={"ai-managed", "anon-vm"})
        self.assertEqual(decide(self.app, "qubes.GetDate", "ai-whonix", "@default"), "deny")


if __name__ == "__main__":
    unittest.main()
