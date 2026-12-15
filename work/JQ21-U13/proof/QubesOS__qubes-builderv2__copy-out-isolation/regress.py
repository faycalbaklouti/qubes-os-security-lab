# Normal-use copy-out regression through the real QubesExecutor (real disposable, qrexec, qfile-unpacker).
import logging, os, shutil, sys
from pathlib import Path
sys.path.insert(0, ".")
from qubesbuilder.executors.qubes import LinuxQubesExecutor

label = sys.argv[1]
art = Path.home() / "art"
shutil.rmtree(art, ignore_errors=True)
(art / "rpm").mkdir(parents=True)
(art / "rpm" / "pkg-1.0-1.noarch.rpm").write_text("OLD\n")
(art / "sources" / "comp-a").mkdir(parents=True)
(art / "sources" / "comp-a" / "stale.txt").write_text("stale\n")
(art / "sources" / "other").mkdir()
(art / "sources" / "other" / "keep.txt").write_text("keep\n")

logging.basicConfig(level=logging.WARNING)
ex = LinuxQubesExecutor(dispvm="e2e-jq21-bdvm")
ex.log = logging.getLogger("regress")
cmd = [
    "mkdir -p /builder/build/rpm /builder/comp-a/sub",
    "echo NEW > /builder/build/rpm/pkg-1.0-1.noarch.rpm",
    "echo new > /builder/comp-a/sub/f",
    "ln -s f /builder/comp-a/sub/link",
]
copy_out = [
    (Path("/builder/build/rpm/pkg-1.0-1.noarch.rpm"), art / "rpm"),
    (Path("/builder/build/rpm/pkg-debuginfo-1.0-1.noarch.rpm"), art / "rpm"),
    (Path("/builder/comp-a"), art / "sources"),
]
ex.run(cmd, [], copy_out, no_fail_copy_out_allowed_patterns=["-debuginfo"])
c = art / "sources" / "comp-a"
print(f"[{label}] single file replaced: {(art / 'rpm' / 'pkg-1.0-1.noarch.rpm').read_text().strip()}")
print(f"[{label}] missing -debuginfo file ignored: {not (art / 'rpm' / 'pkg-debuginfo-1.0-1.noarch.rpm').exists()}")
print(f"[{label}] dir copied: sub/f={(c / 'sub' / 'f').read_text().strip()} sub/link -> {os.readlink(c / 'sub' / 'link')} reads {(c / 'sub' / 'link').read_text().strip()}")
print(f"[{label}] old dir replaced (stale.txt gone): {not (c / 'stale.txt').exists()}")
print(f"[{label}] sibling untouched: {(art / 'sources' / 'other' / 'keep.txt').read_text().strip()}")
print(f"[{label}] leftover staging dirs: {[p.name for d in (art / 'rpm', art / 'sources') for p in d.iterdir() if p.name.startswith('.copy-out-')]}")
