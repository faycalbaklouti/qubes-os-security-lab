#!/usr/bin/env python3
import sys
import os
import tempfile
import pathlib

TREES = {
    "r44": "<lanes>/qubeswave/trees/r44/qubes-core-admin",
    "r43": "<lanes>/qubeswave/trees/r43/qubes-core-admin",
}

def run_tree(tag, path):
    print(f"================ TREE: {tag} ({path}) ================")
    for mod in list(sys.modules):
        if mod == "qubes" or mod.startswith("qubes."):
            del sys.modules[mod]
    sys.path.insert(0, path)
    try:
        import qubes
        import qubes.app
        import qubes.config
        import qubes.exc
        import qubes.vm.qubesvm as qvm

        dk_prop = qubes.app.Qubes.default_kernel
        vk_prop = qvm.QubesVM.kernel
        print(f"Qubes.default_kernel: _setter={dk_prop._setter!r}, type={dk_prop.type!r}")
        print(f"QubesVM.kernel:       _setter={vk_prop._setter!r}")

        with tempfile.TemporaryDirectory(prefix=f"h03_{tag}_") as td:
            tdp = pathlib.Path(td)
            kernels_dir = tdp / "vm-kernels"
            (kernels_dir / "6.12").mkdir(parents=True)
            (kernels_dir / "6.12" / "vmlinuz").write_bytes(b"fake-vmlinuz")
            outside_no_vml = tdp / "outside_dir"
            outside_no_vml.mkdir()
            outside_with_vml = tdp / "outside_with_vmlinuz"
            outside_with_vml.mkdir()
            (outside_with_vml / "vmlinuz").write_bytes(b"outside-vmlinuz")
            (outside_with_vml / "default-kernelopts-nopci.txt").write_text("injected_opt=1")
            outside_file = tdp / "secret_file"
            outside_file.write_text("exists")

            orig_base = qubes.config.qubes_base_dir
            qubes.config.qubes_base_dir = str(tdp)
            try:
                class DummyObj:
                    def property_get_def(self, name):
                        return dk_prop if name == "default_kernel" else vk_prop
                dummy = DummyObj()

                test_vals = [
                    ("VALID_KERNEL", "6.12"),
                    ("TRAV_EXISTING_DIR_NO_VML", "../outside_dir"),
                    ("TRAV_MISSING_DIR", "../definitely_missing_dir"),
                    ("ABS_EXISTING_FILE", str(outside_file)),
                    ("ABS_MISSING_FILE", str(tdp / "no_such_file")),
                    ("TRAV_DIR_WITH_VML", "../outside_with_vmlinuz"),
                    ("ABS_DIR_WITH_VML", str(outside_with_vml)),
                    ("DOT", "."),
                    ("DOTDOT", ".."),
                ]
                for label, val in test_vals:
                    try:
                        qubes.app.validate_kernel(dummy, "default_kernel", val)
                        resolved = os.path.normpath(os.path.join(
                            qubes.config.qubes_base_dir,
                            qubes.config.system_path["qubes_kernels_base_dir"],
                            val,
                        ))
                        print(f"VALIDATE_KERNEL {label:26s} val={val!r:34s} -> ACCEPTED (resolved={resolved})")
                    except qubes.exc.QubesPropertyValueError as exc:
                        print(f"VALIDATE_KERNEL {label:26s} val={val!r:34s} -> {exc}")

                for label, val in [("SLASH", "../outside_dir"), ("DOT", "."), ("DOTDOT", "..")]:
                    try:
                        res = qvm._setter_kernel(dummy, vk_prop, val)
                        try:
                            qubes.app.validate_kernel(dummy, "kernel", res)
                            vk_res = "validate_kernel=ACCEPTED"
                        except qubes.exc.QubesPropertyValueError as exc:
                            vk_res = f"validate_kernel={exc}"
                        print(f"SETTER_KERNEL   {label:26s} val={val!r:34s} -> setter={res!r} | {vk_res}")
                    except qubes.exc.QubesPropertyValueError as exc:
                        print(f"SETTER_KERNEL   {label:26s} val={val!r:34s} -> setter REJECTED: {exc}")
            finally:
                qubes.config.qubes_base_dir = orig_base
    finally:
        sys.path.pop(0)

if __name__ == "__main__":
    for tag, p in TREES.items():
        run_tree(tag, p)
