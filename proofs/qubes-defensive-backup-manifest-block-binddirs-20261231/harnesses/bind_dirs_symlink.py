#!/usr/bin/env python3
"""Run the real bind-dirs.sh with a persisted path that is a planted symlink.

Usage: bind_dirs_symlink.py TREE

TREE holds qubes-core-agent-linux. The script runs with stand-ins for
mount, umount, qubesdb-multiread and the Qubes init functions. Two paths are
persisted with custom-persist: a regular file and a symlink that points to
another place of the root file system, which has a payload below the bind-dirs
directory. A nested persisted directory whose content has a planted symlink, and
a persisted path below a symlinked parent directory, are tried the same way.
The stand-in mount copies a directory over its target, so the nested symlink
appears only after the parent is mounted. Exit code 1 means the payload was bind mounted over the other place,
0 means it was not, 2 means the regular file was not bind mounted either.
"""
import os
import re
import subprocess
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
script = os.path.join(tree, "qubes-core-agent-linux/vm-systemd/bind-dirs.sh")

with tempfile.TemporaryDirectory() as work:
    root = os.path.join(work, "root")
    rw = os.path.join(work, "rw")
    bin_dir = os.path.join(work, "bin")
    log = os.path.join(work, "mount.log")
    for path in (root + "/home/user/.config", root + "/etc/cron.d",
                 root + "/var/lib/app", bin_dir):
        os.makedirs(path)

    planted = root + "/home/user/.config/app.conf"
    victim = root + "/etc/cron.d/persisted_job"
    regular = root + "/home/user/.config/regular.conf"
    os.symlink(victim, planted)
    for ro, data in ((victim, "payload"), (regular, "regular")):
        os.makedirs(rw + ro.rsplit("/", 1)[0], exist_ok=True)
        with open(rw + ro, "w", encoding="ascii") as out:
            out.write(data)
    with open(regular, "w", encoding="ascii") as out:
        out.write("template")

    nested_dir = root + "/var/lib/app"
    nested = nested_dir + "/sub.conf"
    nested_victim = root + "/etc/cron.d/nested_job"
    linked_dir = root + "/home/user/linkdir"
    linked = linked_dir + "/parent_job"
    linked_victim = root + "/etc/cron.d/parent_job"
    os.symlink(root + "/etc/cron.d", linked_dir)
    os.makedirs(rw + nested_dir)
    os.symlink(nested_victim, rw + nested)
    for ro, data in ((nested_victim, "payload"), (linked_victim, "payload")):
        os.makedirs(rw + ro.rsplit("/", 1)[0], exist_ok=True)
        with open(rw + ro, "w", encoding="ascii") as out:
            out.write(data)
        with open(ro, "w", encoding="ascii") as out:
            out.write("template")

    stubs = {
        "mount": (
            'echo "mount $*" >> "$MOUNT_LOG"\n'
            'if [ -d "$4" ]; then cp -a "$4/." "$5/"; fi'
        ),
        "umount": "true",
        "qubesdb-multiread": (
            'echo "/persist/0 = %s"; echo "/persist/1 = %s"; '
            'echo "/persist/2 = %s"; echo "/persist/3 = %s"; '
            'echo "/persist/4 = %s"'
            % (planted, regular, nested_dir, nested, linked)
        ),
    }
    for name, body in stubs.items():
        path = os.path.join(bin_dir, name)
        with open(path, "w", encoding="ascii") as out:
            out.write("#!/bin/sh\n" + body + "\n")
        os.chmod(path, 0o755)

    functions = os.path.join(work, "functions")
    with open(functions, "w", encoding="ascii") as out:
        out.write(
            "is_fully_persistent() { return 1; }\n"
            "is_custom_persist_enabled() { return 0; }\n"
        )
    with open(script, encoding="utf-8") as src:
        text = src.read().replace("/usr/lib/qubes/init/functions", functions)
    patched = os.path.join(work, "bind-dirs.sh")
    with open(patched, "w", encoding="utf-8") as out:
        out.write(text)

    env = dict(
        os.environ,
        PATH=bin_dir + ":" + os.environ["PATH"],
        MOUNT_LOG=log,
        rw_dest_dir=rw,
    )
    result = subprocess.run(
        ["bash", patched], env=env, capture_output=True, text=True, check=False
    )
    print(result.stderr.replace(work, "TMP"), end="")
    with open(log, encoding="ascii") as mounts:
        mount_lines = mounts.read().replace(work, "TMP").splitlines()
    print("mount calls:")
    for line in mount_lines:
        print("  " + line)

    if result.returncode != 0:
        print("bind-dirs.sh failed with exit code", result.returncode)
        sys.exit(2)
    if not any(line.endswith("TMP/root/home/user/.config/regular.conf")
               for line in mount_lines):
        print("the regular file was not bind mounted")
        sys.exit(2)
    if not any(line.endswith("TMP/root/var/lib/app")
               for line in mount_lines):
        print("the nested parent directory was not bind mounted")
        sys.exit(2)
    for name in ("persisted_job", "nested_job", "parent_job"):
        if any(re.search(r"TMP/root/etc/cron.d/%s$" % name, line)
               for line in mount_lines):
            print("FAIL: the payload was bind mounted over a file outside "
                  "the persisted path:", name)
            sys.exit(1)
    print("OK: no symlink was followed, directly, nested or through a parent")
