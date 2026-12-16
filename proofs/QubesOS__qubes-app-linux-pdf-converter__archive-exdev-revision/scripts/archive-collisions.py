
import errno, os, shutil, sys, tempfile
from pathlib import Path
def main_v(src, archive):
    Path.mkdir(archive, exist_ok=True); src.rename(Path(archive, src.name))
def tree_v(src, archive):
    Path.mkdir(archive, exist_ok=True)
    target = Path(archive, src.name)
    try: src.rename(target)
    except OSError as e:
        if e.errno != errno.EXDEV: raise
        shutil.move(src, target)
def critic_v(src, archive):
    Path.mkdir(archive, exist_ok=True)
    try: src.rename(Path(archive, src.name))
    except OSError as e:
        if e.errno != errno.EXDEV: raise
        shutil.move(src, archive)
for fs_src in ("/dev/shm", "/tmp"):
  for name, f in (("main", main_v), ("tree 3129662", tree_v), ("tree 3d0ea89", critic_v)):
    for case in ("free", "file", "dir"):
        s = Path(tempfile.mkdtemp(dir=fs_src)); a = Path(tempfile.mkdtemp(dir="/var/tmp"))/"arch"; a.mkdir()
        src = s/"a.pdf"; src.write_bytes(b"new")
        if case == "file": (a/"a.pdf").write_bytes(b"old")
        if case == "dir": (a/"a.pdf").mkdir()
        try: f(src, a); res = "ok"
        except Exception as e: res = type(e).__name__
        arch = a/"a.pdf"
        state = ("dir:" + ",".join(os.listdir(arch))) if arch.is_dir() else (arch.read_bytes().decode() if arch.exists() else "-")
        print(f"src={fs_src:8} {name:13} {case:5} -> {res:22} source {'kept' if src.exists() else 'gone'}, archive/a.pdf={state}")
