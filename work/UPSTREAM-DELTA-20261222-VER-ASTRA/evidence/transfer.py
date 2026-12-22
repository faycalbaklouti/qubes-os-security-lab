import errno
import os
from pathlib import Path
from struct import unpack_from
from subprocess import PIPE, Popen, run
from tempfile import TemporaryDirectory
from zlib import crc32

binary = Path("transfer").resolve()
first = b"first input"
second = b"second input"


def test_transfer(mode: str, conflict: str, change: bool) -> None:
    with TemporaryDirectory(dir=".") as base:
        src, dst = Path(base) / "src", Path(base) / "dst"
        src.mkdir()
        dst.mkdir()
        for name, value in (("first", first), ("second", second)):
            path = src / name
            path.write_bytes(value)
            path.chmod(0o600)
            os.utime(path, (1700000000, 1700000000))
        if conflict != "none":
            (dst / "first").write_bytes(b"existing")
        size = 3 * 32 + len(b"first\0second\0") + len(first) + len(second)
        with Popen([binary, "send", mode], cwd=src, stdin=PIPE, stdout=PIPE, stderr=PIPE) as sender:
            assert sender.stdout is not None
            raw = sender.stdout.read(size)
            assert len(raw) == size and raw.endswith(second + bytes(32))
            assert raw.count(second) == 1
            wire = raw.replace(second, b"Second input") if change else raw
            recv = run([binary, conflict, mode], cwd=dst, input=wire, capture_output=True, timeout=5)
            code, _, checksum = unpack_from("=IIQ", recv.stdout)
            _, diag = sender.communicate(recv.stdout, timeout=5)
        assert recv.returncode == code
        assert b"Sanitizer" not in diag + recv.stderr and b"runtime error" not in diag + recv.stderr
        assert (dst / "first").read_bytes() == (first if conflict == "none" else b"existing")
        if conflict == "default":
            assert code == errno.EEXIST and not (dst / "second").exists()
            assert b"already exists" in diag
        else:
            assert checksum == crc32(wire)
            assert (checksum != crc32(raw)) == change
            assert (dst / "second").read_bytes() == (b"Second input" if change else second)
            if conflict == "skip":
                assert code == errno.ECANCELED and b"skipped there" in diag
                assert b"checksum" not in diag
            else:
                assert code == 0
                assert diag == (b"File transfer failed: checksum mismatch" if change else b"")
        assert sender.returncode == int(change or conflict != "none")
        print(mode, conflict, change, f"{crc32(raw):08x}", f"{checksum:08x}",
              code, sender.returncode, diag.decode() or "OK")


for variant in ("direct", "proc"):
    for action in ("none", "skip"):
        for alter in (False, True):
            test_transfer(variant, action, alter)
    test_transfer(variant, "default", False)
