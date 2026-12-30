#!/usr/bin/python3
"""Runs BootLoader._preserve_some_boot_args() of an Anaconda tree that has the
Qubes patches applied, on the installer command lines below, with the real
KernelArguments class of the same tree.

usage: test_preserve_boot_args.py <anaconda source tree>
"""
import ast
import os
import sys


def load_preserve_function(tree):
    sys.path.insert(0, tree)
    from pyanaconda.core import constants
    from pyanaconda.core.kernel import KernelArguments

    path = os.path.join(tree, "pyanaconda/modules/storage/bootloader/base.py")
    with open(path, encoding="utf-8") as source:
        module = ast.parse(source.read())
    method = next(
        node
        for cls in module.body
        if isinstance(cls, ast.ClassDef) and cls.name == "BootLoader"
        for node in cls.body
        if isinstance(node, ast.FunctionDef)
        and node.name == "_preserve_some_boot_args"
    )
    code = compile(
        ast.Module(body=[method], type_ignores=[]), path, "exec"
    )
    return code, KernelArguments, constants


class BootArgs(list):
    def add(self, arg):
        self.append(arg)


class FakeBootLoader:
    def __init__(self):
        self.boot_args = BootArgs()


def preserved(code, kernel_arguments_class, constants, cmdline):
    namespace = {
        "os": os,
        "kernel_arguments": kernel_arguments_class.from_string(cmdline),
        "CMDLINE_APPEND": constants.CMDLINE_APPEND,
    }
    exec(code, namespace)  # pylint: disable=exec-used
    loader = FakeBootLoader()
    namespace["_preserve_some_boot_args"](loader)
    return list(loader.boot_args)


CASES = (
    (
        "two blacklisted modules stay two options",
        "modprobe.blacklist=nouveau modprobe.blacklist=amdgpu",
        ["modprobe.blacklist=nouveau", "modprobe.blacklist=amdgpu"],
    ),
    (
        "two hidden PCI devices stay two options",
        "rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=00:1f.0",
        ["rd.qubes.hide_pci=00:14.0", "rd.qubes.hide_pci=00:1f.0"],
    ),
    (
        "single options and flags are copied as before",
        "quiet nomodeset pci=noaer modprobe.blacklist=nouveau",
        ["quiet", "nomodeset", "pci=noaer", "modprobe.blacklist=nouveau"],
    ),
    (
        "installer only and denied options are still left out",
        "inst.ks=hd:sda1:/ks.cfg stage2=hd:LABEL=Q resume=/dev/sda2 rd.luks=0",
        [],
    ),
)


def main():
    code, kernel_arguments_class, constants = load_preserve_function(
        sys.argv[1]
    )
    failures = 0
    for name, cmdline, expected in CASES:
        got = preserved(code, kernel_arguments_class, constants, cmdline)
        ok = got == expected
        failures += not ok
        print("[%s] %s: %s" % ("PASS" if ok else "FAIL", name, got))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
