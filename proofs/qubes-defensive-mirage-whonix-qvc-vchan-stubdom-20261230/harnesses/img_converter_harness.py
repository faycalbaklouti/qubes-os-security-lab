#!/usr/bin/env python3
"""Checks for qubes-app-linux-img-converter.

Usage: REPO_DIR=<qubes-app-linux-img-converter checkout> python3 img_converter_harness.py
"""
import importlib.machinery
import importlib.util
import os
import subprocess
import sys
import types
import unittest
import urllib.parse

REPO_DIR = os.environ["REPO_DIR"]


def load(name, relpath):
    path = os.path.join(REPO_DIR, relpath)
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class SetWallpaper(unittest.TestCase):
    def test_gnome_uri_is_percent_encoded(self):
        sys.modules["qubesadmin"] = types.ModuleType("qubesadmin")
        sys.modules["qubesimgconverter"] = types.ModuleType("qubesimgconverter")
        module = load("qvm_set_wallpaper", "qvm-set-wallpaper")
        calls = []
        module.subprocess = types.SimpleNamespace(
            check_call=lambda cmd, **kw: calls.append(cmd),
            call=lambda cmd, **kw: calls.append(cmd),
            DEVNULL=subprocess.DEVNULL,
        )
        os.environ["XDG_CURRENT_DESKTOP"] = "GNOME"
        path = "/home/user/My Wallpapers/100% #1.png"
        self.assertTrue(module.set_wallpaper(path))
        uri = calls[0][-1]
        parsed = urllib.parse.urlsplit(uri)
        self.assertEqual(parsed.fragment, "")
        self.assertEqual(urllib.parse.unquote(parsed.path), path)


class FakeFile:
    def __init__(self, name, gone=False):
        self.name = name
        self.gone = gone

    def is_gone(self):
        return self.gone

    def get_location(self):
        return types.SimpleNamespace(get_path=lambda: "/home/user/" + self.name)


class NautilusExtension(unittest.TestCase):
    def test_missing_file_does_not_stop_the_others(self):
        spawned = []
        glib = types.SimpleNamespace(
            spawn_async=lambda cmd: spawned.append(cmd) or [1],
            spawn_close_pid=lambda pid: None,
        )
        repository = types.ModuleType("gi.repository")
        repository.GLib = glib
        repository.GObject = types.SimpleNamespace(GObject=type("GObject", (), {}))
        repository.Nautilus = types.SimpleNamespace(MenuProvider=type("MP", (), {}))
        gi = types.ModuleType("gi")
        gi.repository = repository
        sys.modules["gi"] = gi
        sys.modules["gi.repository"] = repository
        module = load("qvm_convert_img_nautilus", "qvm_convert_img_nautilus.py")
        extension = module.ConvertImgItemExtension()
        extension.on_menu_item_clicked(
            None, [FakeFile("gone.png", gone=True), FakeFile("here.png")]
        )
        self.assertEqual(
            spawned, [["/usr/lib/qubes/qvm-convert-img.gnome", "/home/user/here.png"]]
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
