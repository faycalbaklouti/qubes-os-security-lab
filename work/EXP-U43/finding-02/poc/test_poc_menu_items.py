"""PoC: the hub (and a lead) may write any text into a qube's menu-items, which
dom0's qvm-appmenus joins into icon paths (QubesOS/qubes-issues#11324).
Run from the qubes-mcp checkout's tests/ directory with PYTHONPATH=<qrexec>:.
"""
import pathlib
import sys

HERE = pathlib.Path.cwd()
sys.path.insert(0, str(HERE.parent / "dom0"))
sys.path.insert(0, str(HERE))

from test_projects import LEAD, ProjectBase  # noqa: E402

BAD = ["../../../../../../home/user/Pictures/photo.desktop",
       "/home/user/.local/share/icons/vault.desktop",
       "../../vault/apps.icons/org.gnome.Nautilus.desktop"]


class MenuItems(ProjectBase):
    def test_control_a_plain_entry_is_accepted(self):
        r = self.call("qmcp.SetFeatureAIManaged",
                      {"name": "ai-hubq", "feature": "menu-items", "value": "firefox.desktop"})
        self.assertTrue(r.get("ok"), r)

    def test_the_hub_cannot_put_a_path_into_menu_items(self):
        for value in BAD:
            for key in ("menu-items", "default-menu-items"):
                r = self.call("qmcp.SetFeatureAIManaged",
                              {"name": "ai-hubq", "feature": key, "value": value})
                print(f"hub {key}={value!r} -> {r} stored="
                      f"{self.app.domains['ai-hubq'].features.get(key)!r}")
                self.assertFalse(r.get("ok"), (key, value))

    def test_a_lead_cannot_put_a_path_into_menu_items(self):
        r = self.lcall("qmcp.SetFeatureAIManaged",
                       {"name": "ai-osint-w1", "feature": "menu-items", "value": BAD[0]}, lead=LEAD)
        print("lead ->", r)
        self.assertFalse(r.get("ok"))
