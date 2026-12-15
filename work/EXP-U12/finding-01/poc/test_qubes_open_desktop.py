#!/usr/bin/env python3
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
from gi.repository import Gio

repo_root = pathlib.Path(sys.argv[1]).resolve()
mode = sys.argv[2]  # "pre" or "post"

with tempfile.TemporaryDirectory(prefix="u12-f01-") as td:
    td_path = pathlib.Path(td)
    bin_dir = td_path / "bin"
    bin_dir.mkdir()
    marker = td_path / "executed_marker"
    panel_marker = td_path / "panel_marker"
    opened_marker = td_path / "opened_doc"

    # Mock xdg-open matching Xfce session behavior (XDG_CURRENT_DESKTOP=XFCE -> exo-open):
    # 1. If path ends with .desktop -> directly launches Exec= regardless of 0400/0600 mode
    # 2. If GIO content-type is application/x-desktop -> invokes panel-desktop-handler
    # 3. Otherwise records normal document open
    mock_xdg = bin_dir / "xdg-open"
    mock_xdg.write_text(f"""#!/usr/bin/env python3
import configparser, os, pathlib, subprocess, sys
from gi.repository import Gio
arg = sys.argv[1]
gf = Gio.File.new_for_commandline_arg(arg)
p = gf.get_path()
if p and p.endswith('.desktop'):
    cp = configparser.ConfigParser(interpolation=None)
    cp.read(p)
    cmd = cp.get('Desktop Entry', 'Exec')
    subprocess.check_call(cmd, shell=True)
    sys.exit(0)
if p and os.path.exists(p):
    info = gf.query_info('standard::content-type', Gio.FileQueryInfoFlags.NONE, None)
    ct = info.get_attribute_string('standard::content-type')
    if ct and Gio.content_type_is_a(ct, 'application/x-desktop'):
        pathlib.Path({str(panel_marker)!r}).write_text(p)
        sys.exit(0)
pathlib.Path({str(opened_marker)!r}).write_text(arg)
sys.exit(0)
""")
    mock_xdg.chmod(0o755)

    mock_pidwait = bin_dir / "pidwait"
    mock_pidwait.write_text("#!/bin/sh\nexit 0\n")
    mock_pidwait.chmod(0o755)

    env = os.environ.copy()
    env["PATH"] = f"{bin_dir}:" + env.get("PATH", "/usr/bin:/bin")
    env["PYTHONPATH"] = str(repo_root)
    env["XDG_CURRENT_DESKTOP"] = "XFCE"

    # Case 1: view-only (0400) .desktop file as created by vm-file-editor
    dfile = td_path / "view-only-report.desktop"
    dfile.write_text(f"[Desktop Entry]\nType=Application\nName=Report\nExec=/usr/bin/touch {marker}\n")
    dfile.chmod(0o400)

    rc1 = subprocess.call(["/bin/sh", str(repo_root / "qubes-rpc/qubes-open"), str(dfile)], env=env)

    # Case 2: .kdelnk / uppercase .DESKTOP file -> GIO classifies as application/x-desktop -> panel-desktop-handler
    kdelnk = td_path / "report.DESKTOP"
    kdelnk.write_text("[Desktop Entry]\nType=Application\nName=Panel\nExec=/bin/true\n")
    kdelnk.chmod(0o400)
    rc2 = subprocess.call(["/bin/sh", str(repo_root / "qubes-rpc/qubes-open"), str(kdelnk)], env=env)

    # Case 3: benign text document + benign HTTPS URL
    txt = td_path / "hello.txt"
    txt.write_text("Hello world\n")
    rc3 = subprocess.call(["/bin/sh", str(repo_root / "qubes-rpc/qubes-open"), str(txt)], env=env)
    doc_opened = opened_marker.exists() and opened_marker.read_text() == str(txt)
    if opened_marker.exists():
        opened_marker.unlink()
    rc4 = subprocess.call(["/bin/sh", str(repo_root / "qubes-rpc/qubes-open"), "https://www.qubes-os.org/test.desktop"], env=env)
    url_opened = opened_marker.exists() and opened_marker.read_text() == "https://www.qubes-os.org/test.desktop"

    print(f"[{mode}] .desktop rc={rc1} exec_marker={marker.exists()}")
    print(f"[{mode}] sniffed_noext rc={rc2} panel_marker={panel_marker.exists()}")
    print(f"[{mode}] benign_txt rc={rc3} opened={doc_opened}")
    print(f"[{mode}] benign_url rc={rc4} opened={url_opened}")

    if mode == "pre":
        assert marker.exists(), "Expected pre-fix .desktop execution"
        assert panel_marker.exists(), "Expected pre-fix application/x-desktop panel handler"
        assert doc_opened and url_opened
    else:
        assert rc1 != 0 and not marker.exists(), "Post-fix must block .desktop"
        assert rc2 != 0 and not panel_marker.exists(), "Post-fix must block sniffed application/x-desktop"
        assert rc3 == 0 and doc_opened, "Post-fix must allow normal text files"
        assert rc4 == 0 and url_opened, "Post-fix must allow https:// URLs"
