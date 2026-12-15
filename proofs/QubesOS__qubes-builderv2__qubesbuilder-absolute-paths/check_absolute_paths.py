#!/usr/bin/python3
import subprocess
import sys
import tempfile
from pathlib import Path

checkout = sys.argv[1]
sys.path.insert(0, checkout)
from qubesbuilder.common import get_archive_name
from qubesbuilder.component import ComponentError, QubesComponent

head = subprocess.check_output(
    ["git", "-C", checkout, "rev-parse", "HEAD"], text=True
).strip()
print(f"qubes-builderv2 {head}, Python {sys.version.split()[0]}")


def load(label, files_entry):
    with tempfile.TemporaryDirectory() as tmp:
        source_dir = Path(tmp) / "c"
        source_dir.mkdir()
        (source_dir / "version").write_text("1.0\n")
        (source_dir / ".qubesbuilder").write_text(
            "source:\n  files:\n  - " + files_entry + "\n"
        )
        try:
            QubesComponent(source_dir=source_dir).get_parameters()
            print(f".qubesbuilder with {label}: accepted")
        except ComponentError as e:
            print(f".qubesbuilder with {label}: rejected ({e})")


git = "git-url: https://example.org/x.git\n    tag: v1\n    "
load("pubkeys ../../etc/passwd", git + "pubkeys: [../../etc/passwd]")
load("pubkeys /etc/passwd", git + "pubkeys: [/etc/passwd]")
load("git-basename /tmp/victim", git + "git-basename: /tmp/victim")

print(
    "Path('/builder/sources/c') / '/etc/passwd' =",
    Path("/builder/sources/c") / "/etc/passwd",
)
name = get_archive_name(
    {"git-url": "https://example.org/x.git", "tag": "v1", "git-basename": "/tmp/victim"}
)
print("get_archive_name(git-basename /tmp/victim) =", repr(name))
print("Path('/builder/distfiles/c') / name =", Path("/builder/distfiles/c") / name)
