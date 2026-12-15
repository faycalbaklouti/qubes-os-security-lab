# Normal-use and edge copy-out cases through the real LinuxQubesExecutor (real disposable, qrexec and qfile-unpacker).
import logging, os, shutil, subprocess, sys
from pathlib import Path

sys.path.insert(0, ".")
from qubesbuilder.executors import ExecutorError
from qubesbuilder.executors.qubes import LinuxQubesExecutor

label = sys.argv[1]
art = Path.home() / "art"
logging.basicConfig(level=logging.WARNING)


def executor():
    ex = LinuxQubesExecutor(dispvm=os.environ["QUBES_EXECUTOR_DISPVM"])
    ex.log = logging.getLogger("regress")
    return ex


def say(text):
    print(f"[{label}] {text}")


def staging():
    return sorted(str(p.relative_to(art)) for p in art.rglob(".copy-out-*"))


def running(name):
    out = subprocess.run(
        ["qrexec-client-vm", "--", name, "admin.vm.List"],
        stdin=subprocess.DEVNULL, capture_output=True, text=True,
    ).stdout
    return "state=Running" in out


shutil.rmtree(art, ignore_errors=True)
(art / "rpm").mkdir(parents=True)
(art / "rpm" / "pkg-1.0-1.noarch.rpm").write_text("OLD\n")
(art / "sources" / "comp-a").mkdir(parents=True)
(art / "sources" / "comp-a" / "stale.txt").write_text("stale\n")
(art / "sources" / "other").mkdir()
(art / "sources" / "other" / "keep.txt").write_text("keep\n")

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
executor().run(cmd, [], copy_out, no_fail_copy_out_allowed_patterns=["-debuginfo"])
c = art / "sources" / "comp-a"
say(f"single file replaced: {(art / 'rpm' / 'pkg-1.0-1.noarch.rpm').read_text().strip()}")
say(f"missing -debuginfo file ignored: {not (art / 'rpm' / 'pkg-debuginfo-1.0-1.noarch.rpm').exists()}")
say(f"dir copied: sub/f={(c / 'sub' / 'f').read_text().strip()} sub/link -> {os.readlink(c / 'sub' / 'link')} reads {(c / 'sub' / 'link').read_text().strip()}")
say(f"old dir replaced (stale.txt gone): {not (c / 'stale.txt').exists()}")
say(f"sibling untouched: {(art / 'sources' / 'other' / 'keep.txt').read_text().strip()}")
say(f"leftover staging dirs: {staging()}")

img = art / "img"
executor().run(
    [
        "mkdir -p /builder/build",
        "dd if=/dev/zero of=/builder/build/zeros.img bs=1M count=8 status=none",
        "echo end >> /builder/build/zeros.img",
    ],
    [],
    [(Path("/builder/build/zeros.img"), img)],
    dig_holes=True,
)
st = (img / "zeros.img").stat()
say(f"dig_holes: size {st.st_size}, allocated {st.st_blocks * 512}, ends with {(img / 'zeros.img').read_bytes()[-4:]!r}; leftover staging dirs: {staging()}")

(art / "sources" / "comp-b").mkdir()
(art / "sources" / "comp-b" / "old.txt").write_text("old\n")
try:
    executor().run(["true"], [], [(Path("/builder/comp-b"), art / "sources")])
    say("failed copy-out over an older copy: no error")
except ExecutorError as e:
    say(f"failed copy-out over an older copy: ExecutorError; older copy still there: {(art / 'sources' / 'comp-b').exists()}; sources now {sorted(os.listdir(art / 'sources'))}; leftover staging dirs: {staging()}")

links = art / "links"
try:
    executor().run(
        ["mkdir -p /builder/real-c", "echo x > /builder/real-c/f", "ln -s real-c /builder/link-c"],
        [],
        [(Path("/builder/link-c"), links)],
    )
    say(f"source path is a symlink: no error; destination holds {sorted(os.listdir(links))}")
except ExecutorError as e:
    say(f"source path is a symlink: ExecutorError: {str(e)[:80]}; destination holds {sorted(os.listdir(links))}; leftover staging dirs: {staging()}")

ro = art / "ro"
ro.mkdir()
ro.chmod(0o555)
ex = executor()
try:
    ex.run(["mkdir -p /builder/build", "echo NEW > /builder/build/f.txt"], [], [(Path("/builder/build/f.txt"), ro)])
    say("unwritable destination: no error")
except Exception as e:
    name = getattr(e, "kwargs", {}).get("name") or ex.dispvm
    left = running(name)
    say(f"unwritable destination: {type(e).__name__}: {str(e)[:80]}; disposable still running afterwards: {left}")
    if left:
        ex.cleanup()
ro.chmod(0o755)

rodir = art / "rodir"
for attempt in (1, 2):
    ex = executor()
    try:
        ex.run(
            ["mkdir -p /builder/ro-c", "echo x > /builder/ro-c/f", "chmod 555 /builder/ro-c"],
            [],
            [(Path("/builder/ro-c"), rodir)],
        )
        mode = oct((rodir / "ro-c").stat().st_mode & 0o777)
        say(f"read-only directory, copy-out {attempt}: no error; arrived with mode {mode}")
    except Exception as e:
        name = getattr(e, "kwargs", {}).get("name") or ex.dispvm
        left = running(name)
        say(f"read-only directory, copy-out {attempt}: {type(e).__name__}: {str(e)[:90]}; disposable still running afterwards: {left}; leftover staging dirs: {staging()}")
        if left:
            ex.cleanup()
for d in [rodir, *rodir.rglob("*")]:
    if d.is_dir() and not d.is_symlink():
        d.chmod(0o755)
