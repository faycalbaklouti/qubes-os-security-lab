"""Runs main() of qvm-set-wallpaper with a stand-in for the VM and the image
library. Usage: set_wallpaper_cleanup.py <checkout>. Exit status: 0 all checks
pass, 1 a check fails, 2 the script could not be loaded."""
import importlib.machinery
import importlib.util
import os
import pathlib
import sys
import tempfile
import types


class BrokenImage:
    def save(self, path):
        raise OSError("No space left on device")


class GoodImage:
    def save(self, path):
        with open(path.split(":", 1)[1], "wb") as out:
            out.write(b"png")


def load(checkout, image):
    stub = types.ModuleType("qubesimgconverter")
    stub.Image = types.SimpleNamespace(get_from_vm=lambda vm, src: image)
    admin = types.ModuleType("qubesadmin")
    admin.Qubes = lambda: types.SimpleNamespace(domains={"vault": object()})
    sys.modules.update({"qubesimgconverter": stub, "qubesadmin": admin})
    loader = importlib.machinery.SourceFileLoader(
        "qvm_set_wallpaper", str(pathlib.Path(checkout, "qvm-set-wallpaper")))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def run(module, *args):
    sys.argv = ["qvm-set-wallpaper", "vault", "/home/user/a.png", *args]
    try:
        module.main()
    except (OSError, SystemExit) as err:
        return err
    return None


def main():
    checkout = sys.argv[1]
    failed = False

    def check(text, ok):
        nonlocal failed
        print(("ok: " if ok else "FAIL: ") + text)
        failed = failed or not ok

    with tempfile.TemporaryDirectory() as home:
        os.environ["HOME"] = home
        os.environ["XDG_CURRENT_DESKTOP"] = "none"
        try:
            module = load(checkout, BrokenImage())
        except (OSError, SyntaxError, ImportError) as err:
            print("setup: cannot load qvm-set-wallpaper: %s" % err)
            return 2
        wallpapers = pathlib.Path(module.WALLPAPER_DIR)

        err = run(module)
        check("a failed save passes the error on", isinstance(err, OSError))
        check("a failed save leaves no file in the wallpaper directory",
              not list(wallpapers.glob("*")))

        named = pathlib.Path(home, "mine.png")
        named.write_bytes(b"old")
        err = run(module, "--output", str(named))
        check("a failed save passes the error on with --output",
              isinstance(err, OSError))
        check("a file named with --output is left alone",
              named.read_bytes() == b"old")

        for leftover in wallpapers.glob("*"):
            leftover.unlink()
        module = load(checkout, GoodImage())
        err = run(module)
        check("a good image is saved and the unsupported desktop reported",
              isinstance(err, SystemExit) and len(list(wallpapers.glob("wallpaper-*.png"))) == 1)
    return 1 if failed else 0


sys.exit(main())
