#!/usr/bin/env python3
"""
Defensive invariant verification for EXP-U2-06:
udev-block-add-change refresh_another() must pass udev properties to child
invocation without unquoted nullglob deletion of glob-containing labels
(e.g. ID_FS_LABEL=BACKUP* or DISK[1]) or corrupting spaces into colons.
"""
import os
import pathlib
import re
import subprocess
import tempfile
import unittest

SCRIPT_PATH = pathlib.Path(
    os.environ.get("QUBES_LINUX_UTILS_DIR", "/srv/qubes-lab/repos/qubes-linux-utils")
) / "udev" / "udev-block-add-change"


class TestExpU2Finding06(unittest.TestCase):
    def test_refresh_another_preserves_glob_and_space_properties(self):
        script_text = SCRIPT_PATH.read_text(encoding="utf-8")
        m = re.search(r"^refresh_another\(\)\s*\{.*?^\}", script_text, re.M | re.S)
        self.assertIsNotNone(m, "refresh_another() not found")
        func_body = m.group(0)

        with tempfile.TemporaryDirectory() as td:
            bin_dir = pathlib.Path(td) / "bin"
            bin_dir.mkdir()
            fake_udevadm = bin_dir / "udevadm"
            fake_udevadm.write_text(
                "#!/usr/bin/bash\n"
                'if [[ "$*" == *"-q property"* ]]; then\n'
                "  printf 'DEVPATH=/devices/pci0000:00/usb1/block/sda\\n'\n"
                "  printf 'DEVNAME=/dev/sda\\n'\n"
                "  printf 'ID_MODEL=USB Flash Drive\\n'\n"
                "  printf 'ID_FS_LABEL=BACKUP*[2026]\\n'\n"
                "else\n"
                "  printf 'P: /devices/pci0000:00/usb1/block/sda\\n'\n"
                "  printf 'E: DEVPATH=/devices/pci0000:00/usb1/block/sda\\n'\n"
                "  printf 'E: DEVNAME=/dev/sda\\n'\n"
                "  printf 'E: ID_MODEL=USB Flash Drive\\n'\n"
                "  printf 'E: ID_FS_LABEL=BACKUP*[2026]\\n'\n"
                "fi\n",
                encoding="utf-8",
            )
            fake_udevadm.chmod(0o755)

            dumped = pathlib.Path(td) / "env.out"
            child_self = pathlib.Path(td) / "self_probe.sh"
            child_self.write_text(
                "#!/usr/bin/bash\n"
                'if [ "${DEVNAME:-}" = "/dev/sda" ]; then\n'
                f'  printf "ID_MODEL=%s\\nID_FS_LABEL=%s\\n" "${{ID_MODEL:-}}" "${{ID_FS_LABEL:-}}" > {dumped}\n'
                "  exit 0\n"
                "fi\n"
                "shopt -s nullglob\n"
                f"{func_body}\n"
                "cd /\n"
                "refresh_another /devices/pci0000:00/usb1/block/sda\n",
                encoding="utf-8",
            )
            child_self.chmod(0o755)

            env = dict(os.environ)
            env["PATH"] = f"{bin_dir}:{env['PATH']}"
            subprocess.run(["bash", str(child_self)], env=env, check=True)
            out = dumped.read_text(encoding="utf-8")
            self.assertIn("ID_FS_LABEL=BACKUP*[2026]\n", out, f"ID_FS_LABEL lost or corrupted: {out!r}")
            self.assertIn("ID_MODEL=USB Flash Drive\n", out, f"ID_MODEL corrupted: {out!r}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
