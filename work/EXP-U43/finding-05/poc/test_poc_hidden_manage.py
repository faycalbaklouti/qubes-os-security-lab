import pathlib
import sys
import unittest

HERE = pathlib.Path.cwd()
sys.path.insert(0, str(HERE.parent / "dom0"))
sys.path.insert(0, str(HERE))

from qmcp import fleet, projects, proposals
from test_anon import AnonBase


class HiddenTemplateManage(AnonBase):
    def test_hub_qube_manage_refuses_template_used_by_hidden_project(self):
        tpl = self.app.vm("tpl-hid-only", klass="TemplateVM", netvm=None,
                          tags={"ai-managed", "qmcp-guarded"})
        fleet.create_project(self.app, None, "template", tpl.name,
                             templates=[tpl.name], networks=["ai-net-tor"],
                             quota="10G", lead_netvm="ai-net-tor",
                             model="api.example.org:443", anonymous=True, hub_sees=False)
        p = next(v for v in projects.load().values() if v.hidden)
        deps = fleet.outside_dependants(self.app, tpl.name)
        print(f"outside_dependants({tpl.name})={deps}")
        self.assertIn(p.lead, deps)
        r = self.call("qmcp.SubmitProposal",
                      {"type": "qube-manage", "title": "manage hidden tpl", "qube": tpl.name})
        self.assertTrue(r.get("ok"), r)
        doc = proposals.show(self.app, r["id"])
        print("proposal show plan:", doc.get("plan"))
        ok, report = proposals.accept(self.app, r["id"], doc["sha256"], tick=doc["tick"])
        print("proposal accept:", ok, report)
        self.assertFalse(ok)
        self.assertIn("qmcp-guarded", self.tags(tpl.name))

    def test_control_hub_qube_manage_allows_unused_guarded_template(self):
        tpl = self.app.vm("tpl-unused", klass="TemplateVM", netvm=None,
                          tags={"ai-managed", "qmcp-guarded"})
        self.assertEqual(fleet.outside_dependants(self.app, tpl.name), [])
        r = self.call("qmcp.SubmitProposal",
                      {"type": "qube-manage", "title": "manage unused tpl", "qube": tpl.name})
        self.assertTrue(r.get("ok"), r)
        doc = proposals.show(self.app, r["id"])
        ok, report = proposals.accept(self.app, r["id"], doc["sha256"], tick=doc["tick"])
        self.assertTrue(ok, report)
        self.assertNotIn("qmcp-guarded", self.tags(tpl.name))


if __name__ == "__main__":
    unittest.main()
