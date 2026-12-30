#!/usr/bin/python3
"""Runs get_default_tpool() of qubes-anaconda-addon against a fake root
volume: os.stat(), dmsetup, sysfs and lvs are replaced, the function is real.

usage: test_get_default_tpool.py <qubes-anaconda-addon tree>
"""
import builtins
import io
import os
import subprocess
import sys
import types
from unittest import mock

sys.path.insert(0, sys.argv[1])
sys.modules["pyudev"] = mock.MagicMock()
sys.modules["org_qubes_os_initial_setup.constants"] = types.SimpleNamespace(
    TEMPLATES_RPM_PATH="/var/lib/qubes/template-packages/"
)

from org_qubes_os_initial_setup import utils  # noqa: E402

ROOT = (253, 260)


def run(root, table, sysfs_names, vm_pool_exists=False):
    """Return what get_default_tpool() answers, or the exception it raises."""
    dmsetup_calls = []
    real_open = builtins.open

    def fake_stat(path):
        assert path == "/"
        return types.SimpleNamespace(st_dev=os.makedev(*root))

    def fake_check_output(cmd, **_kwargs):
        assert cmd[0] == "dmsetup"
        dmsetup_calls.append(cmd)
        major, minor = int(cmd[2]), int(cmd[4])
        if (major, minor) != root:
            raise subprocess.CalledProcessError(1, cmd)
        return table.encode()

    def fake_check_call(cmd, **_kwargs):
        assert cmd[0] == "lvs"
        if not vm_pool_exists:
            raise subprocess.CalledProcessError(5, cmd)

    def fake_open(path, *args, **kwargs):
        prefix, suffix = "/sys/dev/block/", "/dm/name"
        if path.startswith(prefix) and path.endswith(suffix):
            devnum = path[len(prefix):-len(suffix)]
            if devnum not in sysfs_names:
                raise FileNotFoundError(path)
            return io.StringIO(sysfs_names[devnum] + "\n")
        return real_open(path, *args, **kwargs)

    with mock.patch.object(utils.os, "stat", fake_stat), mock.patch.object(
        utils.subprocess, "check_output", fake_check_output
    ), mock.patch.object(
        utils.subprocess, "check_call", fake_check_call
    ), mock.patch.object(builtins, "open", fake_open):
        try:
            return utils.get_default_tpool()
        except Exception as err:  # pylint: disable=broad-except
            return "%s: %s" % (type(err).__name__, err)


CASES = (
    (
        "root in a thin pool, device minor above 255",
        dict(
            root=ROOT,
            table="0 41943040 thin 253:259 5\n",
            sysfs_names={"253:259": "qubes_dom0-vm--pool-tpool"},
        ),
        ("qubes_dom0", "vm-pool", False),
    ),
    (
        "root in the default root pool creates vm-pool",
        dict(
            root=(253, 3),
            table="0 41943040 thin 253:2 1\n",
            sysfs_names={"253:2": "qubes_dom0-root--pool-tpool"},
        ),
        ("qubes_dom0", "vm-pool", True),
    ),
    (
        "plain LVM root on an encrypted disk",
        dict(
            root=(253, 2),
            table="0 41943040 linear 253:0 2048\n",
            sysfs_names={
                "253:0": "luks-11111111-2222-3333-4444-555555555555",
                "253:2": "qubes_dom0-root",
            },
        ),
        ("qubes_dom0", "vm-pool", True),
    ),
    (
        "plain LVM root on a partition",
        dict(
            root=(253, 1),
            table="0 41943040 linear 259:3 2048\n",
            sysfs_names={"253:1": "qubes_dom0-root"},
        ),
        ("qubes_dom0", "vm-pool", True),
    ),
    (
        "plain LVM root whose volume name ends in -tpool",
        dict(
            root=(253, 1),
            table="0 41943040 linear 259:3 2048\n",
            sysfs_names={"253:1": "qubes_dom0-tpool"},
        ),
        ("qubes_dom0", "vm-pool", True),
    ),
    (
        "plain LVM root that has a vm-pool already",
        dict(
            root=(253, 1),
            table="0 20971520 linear 259:3 2048\n20971520 20971520 linear 259:3 41945088\n",
            sysfs_names={"253:1": "qubes_dom0-root"},
            vm_pool_exists=True,
        ),
        ("qubes_dom0", "vm-pool", False),
    ),
)


def main():
    failures = 0
    for name, scenario, expected in CASES:
        got = run(**scenario)
        ok = got == expected
        failures += not ok
        print("[%s] %s: %s" % ("PASS" if ok else "FAIL", name, got))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
