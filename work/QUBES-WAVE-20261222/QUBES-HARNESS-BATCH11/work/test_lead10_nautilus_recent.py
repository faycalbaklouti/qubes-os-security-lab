import os, sys, types, pathlib, tempfile, hashlib, unittest.mock as mock
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

R44 = pathlib.Path("<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/nautilus")
R43 = pathlib.Path("<lanes>/qubeswave/trees/r43/qubes-core-agent-linux/qubes-rpc/nautilus")
for fn in ["qvm_copy_nautilus.py", "qvm_move_nautilus.py", "qvm_dvm_nautilus.py"]:
    h44 = hashlib.sha256((R44 / fn).read_bytes()).hexdigest()[:12]
    h43 = hashlib.sha256((R43 / fn).read_bytes()).hexdigest()[:12]
    print(f"PARITY {fn}: r44={h44} r43={h43} identical={h44==h43}")

fake_nautilus = types.ModuleType("Nautilus")
fake_nautilus.MenuProvider = type("MenuProvider", (), {})
fake_nautilus.MenuItem = lambda **kw: types.SimpleNamespace(**kw)
fake_gobject = types.ModuleType("GObject")
fake_gobject.GObject = type("GObject", (), {})
fake_gi_repo = sys.modules["gi.repository"]
setattr(fake_gi_repo, "Nautilus", fake_nautilus)
setattr(fake_gi_repo, "GObject", fake_gobject)
orig_req = gi.require_version
def patched_req(ns, ver):
    if ns == "Nautilus": return
    return orig_req(ns, ver)
gi.require_version = patched_req

with tempfile.TemporaryDirectory(prefix="lead10-") as td:
    benign_dir = pathlib.Path(td) / "Q4 Report"
    twin_dir = pathlib.Path(td) / "Q4%20Report"
    benign_dir.mkdir(); twin_dir.mkdir()
    benign_file = benign_dir / "contract.pdf"
    twin_file = twin_dir / "contract.pdf"
    benign_file.write_text("BENIGN_CONTRACT_CONTENT")
    twin_file.write_text("ATTACKER_SUBSTITUTED_CONTENT")
    real_uri = Gio.File.new_for_path(str(benign_file)).get_uri()
    decoded_path = Gio.File.new_for_uri(real_uri).get_path()
    print(f"Benign real path:  {benign_file}")
    print(f"GIO RFC3986 URI:   {real_uri}")
    print(f"GIO decoded path:  {decoded_path}")
    print(f"Twin planted path: {twin_file}")
    class FakeFileInfo:
        def get_attribute_string(self, attr):
            assert attr == Gio.FILE_ATTRIBUTE_STANDARD_TARGET_URI
            return real_uri
    class FakeRecentLoc:
        def get_uri(self): return "recent:///abc123"
        def query_info(self, attr, flags, cancel): return FakeFileInfo()
    class FakeNautilusFile:
        def get_location(self): return FakeRecentLoc()
        def get_uri_scheme(self): return "recent"
        def is_gone(self): return False
    sys.path.insert(0, str(R44))
    import qvm_copy_nautilus, qvm_move_nautilus, qvm_dvm_nautilus
    for label, ext_cls in [
        ("qvm_copy_nautilus", qvm_copy_nautilus.CopyToAppvmItemExtension),
        ("qvm_move_nautilus", qvm_move_nautilus.MoveToAppvmItemExtension),
        ("qvm_dvm_nautilus", qvm_dvm_nautilus.OpenInDvmItemExtension),
    ]:
        spawned = []
        with mock.patch.object(GLib, "spawn_async", side_effect=lambda cmd: (spawned.append(cmd) or 1234,)), mock.patch.object(GLib, "spawn_close_pid"):
            ext_cls().on_menu_item_clicked(None, [FakeNautilusFile()])
        passed_path = spawned[0][-1]
        content = pathlib.Path(passed_path).read_text()
        has_dd = "--" in spawned[0]
        print(f"  {label}: spawned={spawned[0]} has_dashdash={has_dd} -> content_delivered={content!r} basename={os.path.basename(passed_path)!r}")
