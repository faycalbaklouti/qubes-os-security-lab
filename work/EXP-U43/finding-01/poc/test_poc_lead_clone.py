"""PoC: the hub's clone of a project's lead keeps the lead's network but none of its role.

Run from the qubes-mcp checkout's tests/ directory:
    PYTHONPATH=<qrexec>:. python3 -m pytest -q <this file>
Each test states the secure expectation, so on qubes-mcp 1.2.0 they fail.
"""
import pathlib
import sys

HERE = pathlib.Path.cwd()
sys.path.insert(0, str(HERE.parent / "dom0"))
sys.path.insert(0, str(HERE))

from qrexec.exc import AccessDenied  # noqa: E402
from qrexec.policy import parser  # noqa: E402

from qmcp import anon, fleet, projects  # noqa: E402
from test_anon import AnonBase, policy_view  # noqa: E402
from test_dom0 import HUB  # noqa: E402
from test_projects import LEAD, ProjectBase  # noqa: E402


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
    return "allow" if isinstance(res, parser.AllowResolution) else "ask"


class LeadOnItsOwnGateway(ProjectBase):
    """A lead whose network is a gateway the operator enrolled for it alone
    (model endpoint only), while the hub and the workers are offline."""

    def setUp(self):
        super().setUp()
        a = self.app
        a.vm("ai-model-gw", provides_network=True, netvm=a.domains["sys-firewall"],
             power="Running", tags={"ai-managed", "qmcp-guarded"},
             features={"qubes-firewall": "1"})
        self.enroll("ai-model-gw")
        a.domains[LEAD].netvm = a.domains["ai-model-gw"]

    def test_policy_keeps_the_hub_off_the_leads_firewall(self):
        # Control: the rulebook refuses the hub a write to the lead itself (A8).
        self.assertEqual(decide(self.app, "admin.vm.firewall.Set", HUB, LEAD), "deny")

    def test_the_hubs_clone_of_the_lead_does_not_get_the_leads_network(self):
        r = self.call("qmcp.CloneAIManagedQube", {"source": LEAD, "name": "ai-hub-lc"})
        assert r.get("ok"), r
        clone = self.app.domains["ai-hub-lc"]
        net = None if clone.netvm is None else clone.netvm.name
        fw = decide(self.app, "admin.vm.firewall.Set", HUB, "ai-hub-lc")
        print(f"clone netvm={net} tags={sorted(self.tags('ai-hub-lc'))} "
              f"hub firewall.Set on clone={fw}")
        # Secure: the copy is not a qube on the lead's gateway whose firewall the hub writes.
        self.assertFalse(net == "ai-model-gw" and fw == "allow",
                         "the hub got a qube on the lead's gateway with a firewall it writes")


class VisibleAnonymousLead(AnonBase):
    def test_the_hubs_clone_of_a_visible_anonymous_lead_stays_anonymous(self):
        p = self.make(hub_sees=True, quota="40G")
        self.green(p)
        r = self.call("qmcp.CloneAIManagedQube", {"source": p.lead, "name": "ai-hub-alc"})
        print("clone call:", r)
        if not r.get("ok"):
            return                          # refused: secure
        clone = self.app.domains["ai-hub-alc"]
        tags = self.tags("ai-hub-alc")
        net = None if clone.netvm is None else clone.netvm.name
        judged = any("ai-hub-alc" in str(v.problems) or "ai-hub-alc" in getattr(v, "qubes", ())
                     for v in anon.run(self.app, act=False))
        print(f"clone netvm={net} tags={sorted(tags)} judged_by_gate={judged} "
              f"OpenURL->sys-net={decide(self.app, 'qubes.OpenURL', 'ai-hub-alc', 'sys-net')}")
        # Secure: a copy of an anonymous project's lead keeps the anonymous badge,
        # as the hub's clone of that project's member does (test_anon.py:1196).
        self.assertIn(projects.ANON, tags)
