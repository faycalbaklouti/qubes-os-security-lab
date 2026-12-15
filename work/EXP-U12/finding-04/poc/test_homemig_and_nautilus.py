#!/usr/bin/env python3
import ast
import os
import pathlib
import subprocess
import sys
import tempfile
from gi.repository import Gio

repo_root = pathlib.Path(sys.argv[1]).resolve()
mode = sys.argv[2]  # "pre" or "post"

with tempfile.TemporaryDirectory(prefix="u12-f04-") as td:
    base = pathlib.Path(td)
    home_root = base / "rw_home"
    user_home = home_root / "user"
    user_home.mkdir(parents=True)

    # Mock target outside /rw/home owned by root (0:0)
    outside_target = base / "mock_etc_file"
    outside_target.write_text("root_owned_data\n")
    os.chown(outside_target, 0, 0)

    # User-owned directory (old UID 1002 -> migrating to new UID 1000) containing a symlink
    os.chown(user_home, 1002, 1002)
    planted = user_home / "planted_link"
    planted.symlink_to(outside_target)
    os.lchown(planted, 1002, 1002)

    # Mock getent so initialize_home sees user:x:1000:1000::/home/user:/bin/bash
    bin_dir = base / "bin"
    bin_dir.mkdir()
    mock_getent = bin_dir / "getent"
    mock_getent.write_text("#!/bin/sh\necho 'user:x:1000:1000:User:/home/user:/bin/bash'\n")
    mock_getent.chmod(0o755)

    env = {**os.environ, "PATH": f"{bin_dir}:" + os.environ.get("PATH", "/usr/bin:/bin")}
    cmd = f". {str(repo_root / 'init/functions')}; initialize_home {str(home_root)} ifneeded"
    subprocess.run(["/bin/bash", "-e", "-c", cmd], check=True, env=env)

    target_st = os.stat(outside_target)
    link_st = os.lstat(planted)
    print(f"[{mode}] outside_target uid:gid={target_st.st_uid}:{target_st.st_gid} symlink lstat uid:gid={link_st.st_uid}:{link_st.st_gid}")

    # Test Nautilus recent:// target_uri decoding on spaces / UTF-8
    sample_uri = "file:///home/user/My%20Report%202026.pdf"
    naut_src = (repo_root / "qubes-rpc/nautilus/qvm_dvm_nautilus.py").read_text()
    uses_slice = "target_uri[7:]" in naut_src
    decoded = sample_uri[7:] if uses_slice else Gio.File.new_for_uri(sample_uri).get_path()
    print(f"[{mode}] nautilus decoded path for {sample_uri!r} -> {decoded!r}")

    if mode == "pre":
        assert target_st.st_uid == 1000, "Expected pre-fix chown without -h to follow symlink"
        assert decoded == "/home/user/My%20Report%202026.pdf"
    else:
        assert target_st.st_uid == 0 and target_st.st_gid == 0, "Post-fix must not dereference symlinks"
        assert link_st.st_uid == 1000 and link_st.st_gid == 1000, "Post-fix must update symlink lstat owner"
        assert decoded == "/home/user/My Report 2026.pdf"
