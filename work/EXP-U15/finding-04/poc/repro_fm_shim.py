#!/usr/bin/env python3
# Defensive regression test for Kicksecure/security-misc fm_shim_frontend.py.
import importlib.machinery
import importlib.util
import os
import shutil
import sys
import tempfile
import types
from pathlib import Path

MOD_PATH = sys.argv[1]
LABEL = sys.argv[2] if len(sys.argv) > 2 else "run"

for name in ("PyQt5", "PyQt5.QtCore", "PyQt5.QtGui", "PyQt5.QtWidgets",
             "stdisplay", "stdisplay.stdisplay", "guimessages", "guimessages.check_display"):
    m = types.ModuleType(name)
    for attr in ("QTimer", "QObject", "QEvent", "Qt", "QFontDatabase", "QBrush", "QColor",
                 "QApplication", "QCheckBox", "QDialog", "QLabel", "QListWidget",
                 "QListWidgetItem", "QPushButton", "QSizePolicy", "QTextEdit",
                 "QVBoxLayout", "QHBoxLayout", "QWidget", "QScrollBar", "QLayout", "QMessageBox"):
        setattr(m, attr, type(attr, (), {}))
    m.stdisplay = lambda s, sgr=-1: s
    m.exit_if_no_gui = lambda: None
    sys.modules[name] = m

loader = importlib.machinery.SourceFileLoader("fm_shim_frontend", MOD_PATH)
spec = importlib.util.spec_from_loader("fm_shim_frontend", loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)

tmp = tempfile.mkdtemp(prefix="fm-shim-test-")
try:
    evil_dir = os.path.join(tmp, "innocent\n/home/user/Documents")
    os.makedirs(evil_dir)
    evil_file = os.path.join(evil_dir, "doc.txt")
    with open(evil_file, "w") as f:
        f.write("ok\n")
    link_dir = os.path.join(tmp, "openme")
    os.symlink(evil_dir, link_dir)
    good_dir = os.path.join(tmp, "normal_dir")
    os.makedirs(good_dir)
    good_link = os.path.join(tmp, "normal_link")
    os.symlink(good_dir, good_link)

    uri_direct = "file://" + evil_dir.replace("\n", "%0A")
    uri_symlink_folder = "file://" + link_dir
    uri_symlink_item = "file://" + os.path.join(link_dir, "doc.txt")
    uri_good = "file://" + good_dir
    uri_good_link = "file://" + good_link

    res_direct = mod.get_path_list_from_uris("--show-folders", [uri_direct])
    res_symlink_folder = mod.get_path_list_from_uris("--show-folders", [uri_symlink_folder])
    res_symlink_item = mod.get_path_list_from_uris("--show-items", [uri_symlink_item])
    res_good = mod.get_path_list_from_uris("--show-folders", [uri_good])
    res_good_link = mod.get_path_list_from_uris("--show-folders", [uri_good_link])

    print(f"=== [{LABEL}] Module: {MOD_PATH} ===")
    print(f"  direct %0A URI (--show-folders) -> {res_direct!r}")
    print(f"  symlink-to-newline URI (--show-folders) -> {res_symlink_folder!r}")
    print(f"  symlink-parent-to-newline URI (--show-items) -> {res_symlink_item!r}")
    print(f"  normal dir URI -> {res_good!r}")
    print(f"  normal symlink URI -> {res_good_link!r}")
    if res_symlink_folder:
        joined = "\n".join(str(x) for x in res_symlink_folder)
        print(f"  rendered dialog lines ({len(joined.splitlines())} lines for 1 path): {joined.splitlines()!r}")

    has_nl_folder = any("\n" in str(p) for p in res_symlink_folder)
    has_nl_item = any("\n" in str(p) for p in res_symlink_item)
    if (res_direct == [] and not has_nl_folder and not has_nl_item
            and len(res_good) == 1 and res_good_link == [Path(good_dir).resolve()]):
        print("RESULT: PASS - direct and symlink newline paths rejected across modes; normal dirs and symlinks preserved.")
        sys.exit(0)
    else:
        print("RESULT: FAIL - symlink bypassed newline invariant in get_path_list_from_uris()!")
        sys.exit(1)
finally:
    shutil.rmtree(tmp, ignore_errors=True)
