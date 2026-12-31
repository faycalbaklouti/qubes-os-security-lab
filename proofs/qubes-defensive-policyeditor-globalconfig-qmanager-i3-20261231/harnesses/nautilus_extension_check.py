#!/usr/bin/python3
"""Check the command line built by the Nautilus extension of
qubes-app-linux-pdf-converter."""
import importlib.util
import sys
import types
from pathlib import Path

spawned = []


class GObject:
    class GObject:
        pass


class Nautilus:
    class MenuProvider:
        pass

    class MenuItem:
        pass


class GLib:
    @staticmethod
    def spawn_async(cmd):
        spawned.append(cmd)
        return (1,)

    @staticmethod
    def spawn_close_pid(pid):
        pass


class Location:
    def __init__(self, path):
        self.path = path

    def get_path(self):
        return self.path


class FileInfo:
    def __init__(self, path, directory=False):
        self.path = path
        self.directory = directory

    def is_gone(self):
        return False

    def is_directory(self):
        return self.directory

    def get_name(self):
        return Path(self.path).name

    def get_location(self):
        return Location(self.path)


repository = types.ModuleType("gi.repository")
repository.Nautilus = Nautilus
repository.GObject = GObject
repository.GLib = GLib
gi = types.ModuleType("gi")
gi.repository = repository
sys.modules["gi"] = gi
sys.modules["gi.repository"] = repository

path = Path(sys.argv[1]) / "qvm_convert_pdf_nautilus.py"
spec = importlib.util.spec_from_file_location("nautilus_extension", path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

extension = module.ConvertPdfItemExtension()
extension.on_menu_item_clicked(
    None,
    [FileInfo("/home/user/--in-place.pdf"), FileInfo("/home/user/docs", True)],
)

cmd = spawned[0]
files = cmd[2:]
if cmd[:2] != ["/usr/lib/qubes/qvm-convert-pdf.gnome", "--pdf"]:
    sys.exit("FAIL: unexpected command start: %r" % (cmd,))
if not (files and files[0] == "--"):
    sys.exit("FAIL: file names are not after --: %r" % (cmd,))
print("ok: nautilus extension passes -- before the file names")
