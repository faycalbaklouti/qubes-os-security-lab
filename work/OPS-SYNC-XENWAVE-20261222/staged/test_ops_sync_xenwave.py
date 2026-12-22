import py_compile
import subprocess
import sys
import unittest
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Final

import ops_sync
import public_scan

TOOLS: Final = ("test_model_routing.py", "xenwave_coverage.py", "xenwave_prompts.py", "xen-AGENTS.md")
STATE: Final = (
    "xenlab.queue", "xenqi.queue", "xenwave.queue", "xenwave-chunks.tsv", "xenwave-onego.tsv",
    "xenwave-secondpass.json", "xenwave-variant-gaps.json", "xenwave.main.held", "xenwave.pilot.held",
)


class XenWaveExportTest(unittest.TestCase):
    def test_ledger_files_have_unique_restore_paths(self) -> None:
        counts = Counter(ops_sync.FILES.values())
        for folder, names in (("tools", TOOLS), ("state", STATE)):
            for name in names:
                with self.subTest(name=name):
                    target = f"ops/{folder}/{name}"
                    self.assertEqual(ops_sync.FILES.get(f"{ops_sync.HOME}/sec/ledger/{name}"), target)
                    self.assertEqual(counts[target], 1)
                    self.assertNotIn(target, ops_sync.REMOVE)

    def test_sync_compiles(self) -> None:
        with TemporaryDirectory() as tmp:
            py_compile.compile(ops_sync.__file__, cfile=f"{tmp}/ops_sync.pyc", doraise=True)


def scan_copy(ledger: Path) -> None:
    missing = [name for name in TOOLS + STATE if not (ledger / name).is_file()]
    if missing:
        raise SystemExit("Missing snapshot files: " + ", ".join(missing))
    with TemporaryDirectory() as tmp:
        git = ["git", "-C", tmp]
        subprocess.run([*git, "init", "-q"], check=True, timeout=10)
        for name in TOOLS + STATE:
            dst = ops_sync.FILES[f"{ops_sync.LEDGER}/{name}"]
            text = (ledger / name).read_text(encoding="utf-8")
            cleaned = ops_sync.scrub(text, dst)
            if "\0" in cleaned:
                raise SystemExit(f"Binary data in {name}")
            if cleaned != text:
                print(f"Scrubber changed {name}")
            path = Path(tmp) / dst
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(cleaned, encoding="utf-8")
        subprocess.run([*git, "add", "ops"], check=True, timeout=10)
        tree = subprocess.check_output([*git, "write-tree"], text=True, timeout=10).strip()
        result = subprocess.run(
            [sys.executable, "-B", public_scan.__file__, "--repo", tmp, "--ref", tree, "--path", "ops/"],
            stderr=subprocess.PIPE, text=True, timeout=60,
        )
        print(result.stderr, end="", file=sys.stderr)
        if result.returncode:
            raise SystemExit(result.returncode)
        if result.stderr.strip() != f"scanned 13 text files under ops/ at {tree}: 0 hits":
            raise SystemExit("Incomplete scan")


if __name__ == "__main__":
    if sys.argv[1:2] == ["--scan-copy"] and len(sys.argv) == 3:
        scan_copy(Path(sys.argv[2]))
    else:
        unittest.main(module=None, argv=[*sys.argv, "__main__", "test_ops_sync", "test_public_scan"])
