import errno, io, logging, os, subprocess, sys, tempfile
import argparse, types

qubesadmin = types.ModuleType("qubesadmin")
qubesadmin.__path__ = []
qubesadmin_exc = types.ModuleType("qubesadmin.exc")
class QubesException(Exception):
    pass
qubesadmin_exc.QubesException = QubesException
qubesadmin.exc = qubesadmin_exc
qubesadmin_tools = types.ModuleType("qubesadmin.tools")
class DummyQubesArgumentParser(argparse.ArgumentParser):
    def __init__(self, *a, **kw):
        super().__init__()
qubesadmin_tools.QubesArgumentParser = DummyQubesArgumentParser
qubesadmin.tools = qubesadmin_tools
qubesadmin_vm = types.ModuleType("qubesadmin.vm")
class QubesVM:
    pass
qubesadmin_vm.QubesVM = QubesVM
qubesadmin.vm = qubesadmin_vm
sys.modules["qubesadmin"] = qubesadmin
sys.modules["qubesadmin.exc"] = qubesadmin_exc
sys.modules["qubesadmin.tools"] = qubesadmin_tools
sys.modules["qubesadmin.vm"] = qubesadmin_vm

qubesimgconverter = types.ModuleType("qubesimgconverter")
sys.modules["qubesimgconverter"] = qubesimgconverter

xdg = types.ModuleType("xdg")
xdg.__path__ = []
xdg_bd = types.ModuleType("xdg.BaseDirectory")
xdg_bd.xdg_data_home = "/tmp"
xdg_bd.xdg_config_home = "/tmp"
xdg.BaseDirectory = xdg_bd
sys.modules["xdg"] = xdg
sys.modules["xdg.BaseDirectory"] = xdg_bd

sys.path.insert(0, "<lanes>/qubeswave/trees/r44/qubes-desktop-linux-common")
import qubesappmenus
from qubesappmenus import receive

class FakeLabel:
    def __init__(self):
        self.icon = "appvm-red"
        self.color = "0xcc0000"

class FakeVM:
    def __init__(self, name):
        self.name = name
        self.klass = "StandaloneVM"
        self.template_for_dispvms = False
        self.label = FakeLabel()
        self.features = {}
        self.provides_network = False
        self.updateable = True
        self.guivm = None
        self.icon = "appvm-red"
        self.log = logging.getLogger("testvm")
    def __str__(self):
        return self.name

def main():
    with tempfile.TemporaryDirectory(prefix="harness08_") as tmp:
        bin_dir = os.path.join(tmp, "bin")
        data_home = os.path.join(tmp, "data")
        cfg_home = os.path.join(tmp, "cfg")
        base_dir = os.path.join(tmp, "qubes-appmenus")
        os.makedirs(bin_dir)
        os.makedirs(data_home)
        os.makedirs(cfg_home)
        os.makedirs(base_dir)

        xdg_bd.xdg_data_home = data_home
        xdg_bd.xdg_config_home = cfg_home

        stub_xdg = os.path.join(bin_dir, "xdg-desktop-menu")
        with open(stub_xdg, "w") as f:
            f.write("#!/bin/sh\nexit 0\n")
        os.chmod(stub_xdg, 0o755)
        os.environ["PATH"] = f"{bin_dir}:{os.environ['PATH']}"

        qubesappmenus.basedir = base_dir
        am = qubesappmenus.Appmenus()

        print("=== PART A: Q44-G-0161-03 (Guest-controlled .desktop basename near NAME_MAX -> uncaught OSError ENAMETOOLONG) ===")
        vm1 = FakeVM("untrusted-standalone")
        long_stem = "a" * 240
        old_stdin = sys.stdin
        sys.stdin = io.StringIO(f"{long_stem}.desktop:Name=EvilApp\n{long_stem}.desktop:Exec=evil\n")
        parsed = receive.get_appmenus(None)
        sys.stdin = old_stdin
        assert long_stem in parsed
        tpl_dir = os.path.join(base_dir, vm1.name, "apps.templates")
        os.makedirs(tpl_dir, exist_ok=True)
        tpl_file = os.path.join(tpl_dir, f"{long_stem}.desktop")
        with open(tpl_file, "w") as f:
            f.write("[Desktop Entry]\nVersion=1.0\nType=Application\nName=%VMNAME%: EvilApp\nExec=qvm-run -q -a %VMNAME% -- evil\n")
        print(f"Template created in apps.templates/: basename_len={len(os.path.basename(tpl_file))} (<= NAME_MAX 255) exists={os.path.exists(tpl_file)}")

        dest_name = am.desktop_name(vm1, os.path.basename(tpl_file))
        print(f"Computed desktop_name() length={len(dest_name)} (> NAME_MAX 255)")
        caught_a = None
        try:
            am.appmenus_create(vm1)
        except OSError as e:
            caught_a = e
            print(f"appmenus_create(vm1) raised UNCAUGHT OSError: errno={e.errno} ({errno.errorcode.get(e.errno)}) msg={e.strerror}")
        assert caught_a is not None and caught_a.errno == errno.ENAMETOOLONG
        print("VERDICT_0161_03: REPRODUCED")

        print("\n=== PART B: Q44-G-0161-04 (Unbatched xdg-desktop-menu argv -> uncaught OSError E2BIG breaking create AND remove) ===")
        vm2 = FakeVM("flood-standalone")
        tpl_dir2 = os.path.join(base_dir, vm2.name, "apps.templates")
        os.makedirs(tpl_dir2, exist_ok=True)
        n_files = 16000
        body = "[Desktop Entry]\nVersion=1.0\nType=Application\nName=%VMNAME%: X\nExec=qvm-run -q -a %VMNAME% -- x\n"
        for i in range(n_files):
            with open(os.path.join(tpl_dir2, f"appmenu_entry_padding_{"x"*60}_{i:05d}.desktop"), "w") as f:
                f.write(body)
        print(f"Populated {n_files} valid template .desktop files (< appmenus_line_count=100000)")

        caught_create = None
        try:
            am.appmenus_create(vm2)
        except OSError as e:
            caught_create = e
            print(f"appmenus_create(vm2) raised UNCAUGHT OSError: errno={e.errno} ({errno.errorcode.get(e.errno)}) msg={e.strerror}")
        apps_dir2 = os.path.join(base_dir, vm2.name, "apps")
        created_count = len(os.listdir(apps_dir2))
        print(f"Files left in apps/ after failed create: {created_count}")
        assert caught_create is not None and caught_create.errno == errno.E2BIG and created_count >= n_files

        caught_remove = None
        try:
            am.appmenus_remove(vm2)
        except OSError as e:
            caught_remove = e
            print(f"appmenus_remove(vm2) raised UNCAUGHT OSError: errno={e.errno} ({errno.errorcode.get(e.errno)}) msg={e.strerror}")
        still_exists = os.path.exists(apps_dir2)
        leftover = len(os.listdir(apps_dir2)) if still_exists else 0
        print(f"After failed appmenus_remove(vm2): apps_dir_exists={still_exists} leftover_files={leftover} (shutil.rmtree NEVER REACHED)")
        assert caught_remove is not None and caught_remove.errno == errno.E2BIG and still_exists and leftover >= n_files
        print("VERDICT_0161_04: REPRODUCED")

if __name__ == "__main__":
    main()
